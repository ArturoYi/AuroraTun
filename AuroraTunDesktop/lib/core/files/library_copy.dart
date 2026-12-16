import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:aurora_tun_desktop/core/files/file_extension.dart';
import 'package:aurora_tun_desktop/core/files/folder_path.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// 把一个目录里受支持的音频和歌词复制进缓存目录。
///
/// 相同内容只保留一份。源路径、大小和修改时间都没变时直接跳过，不再读文件。
/// 不跟随符号链接，避免循环目录把同一文件复制多次。
/// 缓存目录在源目录里面时，扫描会跳过缓存自身。
enum LibraryCopyPhase { scanning, copying, done, failed }

/// 一次复制的进度快照。由后台 Isolate 产生，界面只负责展示。
final class LibraryCopyUpdate {
  const LibraryCopyUpdate({
    required this.phase,
    this.discovered = 0,
    this.total = 0,
    this.copied = 0,
    this.skipped = 0,
    this.failures = 0,
    this.currentName = '',
    this.message = '',
  });

  final LibraryCopyPhase phase;
  final int discovered;
  final int total;
  final int copied;
  final int skipped;
  final int failures;
  final String currentName;
  final String message;

  bool get isTerminal =>
      phase == LibraryCopyPhase.done || phase == LibraryCopyPhase.failed;
}

/// 在当前 Isolate 中复制，供测试和 [copySupportedLibraryInBackground] 使用。
Future<void> copySupportedLibrary({
  required String sourceDirectory,
  required String destinationDirectory,
  required void Function(LibraryCopyUpdate update) onUpdate,
}) async {
  final progress = _Progress();
  var terminal = false;

  void emit(LibraryCopyPhase phase, {String message = ''}) {
    final update = progress.snapshot(phase, message: message);
    if (update.isTerminal) {
      if (terminal) return;
      terminal = true;
    }
    onUpdate(update);
  }

  try {
    await _copy(
      sourceDirectory: sourceDirectory,
      destinationDirectory: destinationDirectory,
      progress: progress,
      emit: emit,
    );
    emit(LibraryCopyPhase.done, message: _summary(progress));
  } on Object catch (error) {
    emit(LibraryCopyPhase.failed, message: _errorMessage(error));
  }
}

/// 在独立 Isolate 中复制，进度通过流送回界面。
Stream<LibraryCopyUpdate> copySupportedLibraryInBackground({
  required String sourceDirectory,
  required String destinationDirectory,
}) {
  final receivePort = ReceivePort();
  final errorPort = ReceivePort();
  final controller = StreamController<LibraryCopyUpdate>();
  Isolate? isolate;
  var closed = false;

  void shutdown() {
    if (closed) return;
    closed = true;
    isolate?.kill(priority: Isolate.immediate);
    receivePort.close();
    errorPort.close();
    if (!controller.isClosed) controller.close();
  }

  controller.onListen = () async {
    receivePort.listen((message) {
      if (closed || controller.isClosed) return;
      final update = _updateFromWire(message);
      if (update == null) return;
      controller.add(update);
      if (update.isTerminal) shutdown();
    });
    errorPort.listen((_) {
      if (closed || controller.isClosed) return;
      controller.add(
        const LibraryCopyUpdate(
          phase: LibraryCopyPhase.failed,
          message: '复制中断',
        ),
      );
      shutdown();
    });
    try {
      isolate = await Isolate.spawn<List<Object?>>(
        _runLibraryCopyInIsolate,
        [sourceDirectory, destinationDirectory, receivePort.sendPort],
        onError: errorPort.sendPort,
        errorsAreFatal: true,
        debugName: 'library-copy',
      );
    } on Object {
      if (!closed && !controller.isClosed) {
        controller.add(
          const LibraryCopyUpdate(
            phase: LibraryCopyPhase.failed,
            message: '无法开始复制',
          ),
        );
      }
      shutdown();
    }
  };
  controller.onCancel = shutdown;
  return controller.stream;
}

@pragma('vm:entry-point')
Future<void> _runLibraryCopyInIsolate(List<Object?> message) async {
  final source = message.elementAtOrNull(0);
  final destination = message.elementAtOrNull(1);
  final sendPort = message.elementAtOrNull(2);
  if (source is! String || destination is! String || sendPort is! SendPort) {
    return;
  }
  try {
    await copySupportedLibrary(
      sourceDirectory: source,
      destinationDirectory: destination,
      onUpdate: (update) => sendPort.send(_wireOf(update)),
    );
  } on Object {
    sendPort.send(
      _wireOf(
        const LibraryCopyUpdate(
          phase: LibraryCopyPhase.failed,
          message: '复制失败',
        ),
      ),
    );
  }
}

/// 缓存目录里的去重索引。扩展名不在曲库列表里，启动清理时要留下。
const libraryIndexFileName = '.library-index.ndjson';

/// 复制过程中的临时目录。启动时不应再留下内容。
const libraryCopyTempDirectoryName = '.copy-tmp';

final class _Progress {
  int discovered = 0;
  int total = 0;
  int copied = 0;
  int skipped = 0;
  int failures = 0;
  String currentName = '';

  LibraryCopyUpdate snapshot(LibraryCopyPhase phase, {String message = ''}) {
    return LibraryCopyUpdate(
      phase: phase,
      discovered: discovered,
      total: total,
      copied: copied,
      skipped: skipped,
      failures: failures,
      currentName: phase == LibraryCopyPhase.copying ? currentName : '',
      message: message,
    );
  }
}

Future<void> _copy({
  required String sourceDirectory,
  required String destinationDirectory,
  required _Progress progress,
  required void Function(LibraryCopyPhase phase, {String message}) emit,
}) async {
  final source = normalizeFolder(sourceDirectory);
  final destination = normalizeFolder(destinationDirectory);
  if (_pathKey(source) == _pathKey(destination)) {
    throw ArgumentError('不能把缓存目录复制到自己里面');
  }
  if (_isSameOrInside(destination, source)) {
    throw ArgumentError('这个文件夹已经在缓存目录里');
  }

  try {
    await Directory(destination).create(recursive: true);
  } on FileSystemException {
    throw ArgumentError('无法创建缓存目录');
  }
  if (await FileSystemEntity.type(source) != FileSystemEntityType.directory) {
    throw ArgumentError('找不到这个文件夹');
  }

  final tempDir = Directory(p.join(destination, libraryCopyTempDirectoryName));
  final index = _LibraryIndex(File(p.join(destination, libraryIndexFileName)));
  var succeeded = false;
  try {
    emit(LibraryCopyPhase.scanning);
    await _deleteTree(tempDir);
    await tempDir.create(recursive: true);
    await index.open();
    final files = await _collectSupportedFiles(
      source: source,
      destination: destination,
      onDiscovered: (count) {
        progress.discovered = count;
        emit(LibraryCopyPhase.scanning);
      },
    );
    progress.discovered = files.length;
    progress.total = files.length;
    emit(LibraryCopyPhase.scanning);
    await _importAll(
      files: files,
      source: source,
      destination: destination,
      folderName: _cacheFolderName(source),
      tempDir: tempDir,
      index: index,
      progress: progress,
      emit: emit,
    );
    succeeded = true;
  } finally {
    await index.close(compact: succeeded);
    await _deleteTree(tempDir);
  }
}

Future<List<File>> _collectSupportedFiles({
  required String source,
  required String destination,
  required void Function(int discovered) onDiscovered,
}) async {
  final files = <File>[];
  final pending = <({Directory directory, bool isRoot})>[
    (directory: Directory(source), isRoot: true),
  ];
  var visited = 0;

  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    final List<FileSystemEntity> children;
    try {
      children = await current.directory.list(followLinks: false).toList();
    } on FileSystemException {
      if (current.isRoot) throw ArgumentError('无法读取这个文件夹');
      continue;
    }
    for (final entity in children) {
      visited++;
      if (!_isSameOrInside(destination, entity.path)) {
        if (entity is Directory) {
          pending.add((directory: entity, isRoot: false));
        } else if (entity is File && isSupportedLibraryFile(entity.path)) {
          files.add(entity);
        }
      }
      if (visited % 100 == 0) onDiscovered(files.length);
    }
  }

  files.sort((a, b) => a.path.compareTo(b.path));
  return files;
}

Future<void> _importAll({
  required List<File> files,
  required String source,
  required String destination,
  required String folderName,
  required Directory tempDir,
  required _LibraryIndex index,
  required _Progress progress,
  required void Function(LibraryCopyPhase phase, {String message}) emit,
}) async {
  final taken = index.destinations.toSet();
  for (var i = 0; i < files.length; i++) {
    final file = files[i];
    progress.currentName = p.basename(file.path);
    emit(LibraryCopyPhase.copying);
    try {
      await _importOne(
        file: file,
        sequence: i,
        sourceRoot: source,
        destination: destination,
        folderName: folderName,
        tempDir: tempDir,
        index: index,
        taken: taken,
        progress: progress,
      );
    } on FileSystemException {
      progress.failures++;
    } on ArgumentError {
      progress.failures++;
    }
    emit(LibraryCopyPhase.copying);
  }
}

Future<void> _importOne({
  required File file,
  required int sequence,
  required String sourceRoot,
  required String destination,
  required String folderName,
  required Directory tempDir,
  required _LibraryIndex index,
  required Set<String> taken,
  required _Progress progress,
}) async {
  final stat = await file.stat();
  if (stat.type != FileSystemEntityType.file) {
    throw const FileSystemException('找不到这个文件');
  }
  final sourcePath = normalizeFolder(file.path);
  final modifiedMicros = stat.modified.microsecondsSinceEpoch;
  final stamp = index.stampFor(sourcePath);
  if (stamp != null &&
      stamp.size == stat.size &&
      stamp.modifiedMicros == modifiedMicros) {
    final destRelative = index.destFor(stamp.hash);
    if (destRelative != null &&
        _isSafeRelative(destRelative) &&
        await File(p.join(destination, destRelative)).exists()) {
      progress.skipped++;
      return;
    }
  }

  final temp = File(p.join(tempDir.path, '$sequence.tmp'));
  try {
    final hash = await _digest(file, output: temp.openWrite());
    final existing = index.destFor(hash);
    if (existing != null && _isSafeRelative(existing)) {
      final existingFile = File(p.join(destination, existing));
      if (await existingFile.exists()) {
        await index.bind(
          hash: hash,
          dest: existing,
          source: sourcePath,
          size: stat.size,
          modifiedMicros: modifiedMicros,
        );
        progress.skipped++;
        return;
      }
      await _moveIntoPlace(temp, existingFile);
      taken.add(existing);
      await index.bind(
        hash: hash,
        dest: existing,
        source: sourcePath,
        size: stat.size,
        modifiedMicros: modifiedMicros,
      );
      progress.copied++;
      return;
    }

    final preferred = _preferredRelative(folderName, sourceRoot, file.path);
    if (!_isSafeRelative(preferred)) {
      throw ArgumentError('无法确定文件的保存位置');
    }
    final preferredFile = File(p.join(destination, preferred));
    if (await preferredFile.exists() &&
        await preferredFile.length() == await temp.length()) {
      if (await _digest(preferredFile) == hash) {
        await index.bind(
          hash: hash,
          dest: preferred,
          source: sourcePath,
          size: stat.size,
          modifiedMicros: modifiedMicros,
        );
        taken.add(preferred);
        progress.skipped++;
        return;
      }
    }

    final relative = await _allocateRelative(
      destination: destination,
      preferred: preferred,
      hash: hash,
      taken: taken,
    );
    await _moveIntoPlace(temp, File(p.join(destination, relative)));
    taken.add(relative);
    await index.bind(
      hash: hash,
      dest: relative,
      source: sourcePath,
      size: stat.size,
      modifiedMicros: modifiedMicros,
    );
    progress.copied++;
  } finally {
    await _deleteIfExists(temp);
  }
}

Future<String> _allocateRelative({
  required String destination,
  required String preferred,
  required String hash,
  required Set<String> taken,
}) async {
  final candidates = <String>[
    preferred,
    _suffixed(preferred, hash.substring(0, 8)),
    _suffixed(preferred, hash),
  ];
  for (final candidate in candidates) {
    if (!await _occupied(destination, candidate, taken)) return candidate;
  }
  for (var n = 2; n < 100; n++) {
    final candidate = _suffixed(preferred, '$n-${hash.substring(0, 8)}');
    if (!await _occupied(destination, candidate, taken)) return candidate;
  }
  throw ArgumentError('无法确定文件的保存位置');
}

Future<bool> _occupied(
  String destination,
  String relative,
  Set<String> taken,
) async {
  if (!_isSafeRelative(relative) || taken.contains(relative)) return true;
  return File(p.join(destination, relative)).exists();
}

String _preferredRelative(
  String folderName,
  String sourceRoot,
  String filePath,
) {
  var relative = p.normalize(p.relative(filePath, from: sourceRoot));
  if (relative.isEmpty ||
      relative == '.' ||
      p.isAbsolute(relative) ||
      p.split(relative).contains('..')) {
    relative = p.basename(filePath);
  }
  return p.join(folderName, relative);
}

String _suffixed(String relative, String suffix) {
  final directory = p.dirname(relative);
  final name = p.basenameWithoutExtension(relative);
  final extension = p.extension(relative);
  final next = '$name-$suffix$extension';
  if (directory == '.' || directory.isEmpty) return next;
  return p.join(directory, next);
}

String _cacheFolderName(String sourceDirectory) {
  final normalized = normalizeFolder(sourceDirectory);
  final base = p.basename(normalized);
  final safe = _safeSegment(base.isEmpty ? 'folder' : base);
  final digest = sha256.convert(utf8.encode(normalized)).toString();
  return '$safe-${digest.substring(0, 8)}';
}

String _safeSegment(String name) {
  var cleaned = name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').trim();
  cleaned = cleaned.replaceAll(RegExp(r'[. ]+$'), '');
  if (cleaned.isEmpty) return 'folder';
  if (cleaned.length > 80) return cleaned.substring(0, 80);
  return cleaned;
}

Future<void> _moveIntoPlace(File temp, File target) async {
  await target.parent.create(recursive: true);
  try {
    await temp.rename(target.path);
  } on FileSystemException {
    await temp.copy(target.path);
    await temp.delete();
  }
}

final class _DigestCapture implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}

Future<String> _digest(File source, {IOSink? output}) async {
  final capture = _DigestCapture();
  final input = sha256.startChunkedConversion(capture);
  var inputClosed = false;
  try {
    await for (final chunk in source.openRead()) {
      input.add(chunk);
      output?.add(chunk);
    }
    if (output != null) await output.flush();
    input.close();
    inputClosed = true;
    final digest = capture.value;
    if (digest == null) {
      throw const FileSystemException('无法计算文件摘要');
    }
    return digest.toString();
  } finally {
    if (!inputClosed) input.close();
    if (output != null) await output.close();
  }
}

String _summary(_Progress progress) {
  if (progress.total == 0) return '没有找到支持的文件';
  if (progress.copied == 0 && progress.failures == 0) {
    return '没有新文件，跳过重复 ${progress.skipped} 个';
  }
  final parts = <String>['已复制 ${progress.copied} 个'];
  if (progress.skipped > 0) parts.add('跳过重复 ${progress.skipped} 个');
  if (progress.failures > 0) parts.add('失败 ${progress.failures} 个');
  return parts.join('，');
}

String _errorMessage(Object error) {
  if (error is ArgumentError) {
    final message = error.message;
    if (message is String && message.isNotEmpty) return message;
  }
  return '复制失败';
}

String _pathKey(String path) {
  var normalized = p.normalize(path);
  if (Platform.isWindows) {
    normalized = normalized.replaceAll('\\', '/').toLowerCase();
  } else if (Platform.isMacOS) {
    normalized = normalized.toLowerCase();
  }
  if (normalized.length > 1 && normalized.endsWith('/')) {
    normalized = normalized.substring(0, normalized.length - 1);
  }
  return normalized;
}

bool _isSameOrInside(String parent, String child) {
  final parentKey = _pathKey(parent);
  final childKey = _pathKey(child);
  if (parentKey == childKey) return true;
  final prefix = parentKey.endsWith('/') ? parentKey : '$parentKey/';
  return childKey.startsWith(prefix);
}

bool _isSafeRelative(String relative) {
  if (relative.isEmpty || p.isAbsolute(relative)) return false;
  final normalized = p.normalize(relative);
  if (normalized.isEmpty || p.isAbsolute(normalized)) return false;
  return !p.split(normalized).contains('..');
}

Future<void> _deleteIfExists(File file) async {
  if (!await file.exists()) return;
  try {
    await file.delete();
  } on FileSystemException {
    // 临时文件会在下次导入时整目录清掉。
  }
}

Future<void> _deleteTree(Directory directory) async {
  if (!await directory.exists()) return;
  try {
    await directory.delete(recursive: true);
  } on FileSystemException {
    // 下次导入会再清一次。
  }
}

Map<String, Object> _wireOf(LibraryCopyUpdate update) => {
  'phase': update.phase.index,
  'discovered': update.discovered,
  'total': update.total,
  'copied': update.copied,
  'skipped': update.skipped,
  'failures': update.failures,
  'currentName': update.currentName,
  'message': update.message,
};

LibraryCopyUpdate? _updateFromWire(Object? message) {
  if (message is! Map) return null;
  final phaseIndex = message['phase'];
  final discovered = message['discovered'];
  final total = message['total'];
  final copied = message['copied'];
  final skipped = message['skipped'];
  final failures = message['failures'];
  final currentName = message['currentName'];
  final text = message['message'];
  if (phaseIndex is! int ||
      discovered is! int ||
      total is! int ||
      copied is! int ||
      skipped is! int ||
      failures is! int ||
      currentName is! String ||
      text is! String ||
      phaseIndex < 0 ||
      phaseIndex >= LibraryCopyPhase.values.length) {
    return null;
  }
  return LibraryCopyUpdate(
    phase: LibraryCopyPhase.values[phaseIndex],
    discovered: discovered,
    total: total,
    copied: copied,
    skipped: skipped,
    failures: failures,
    currentName: currentName,
    message: text,
  );
}

final class _Stamp {
  const _Stamp({
    required this.hash,
    required this.size,
    required this.modifiedMicros,
  });

  final String hash;
  final int size;
  final int modifiedMicros;
}

/// 去重索引。相同内容的哈希对应一个缓存路径，源文件再记大小和修改时间。
final class _LibraryIndex {
  _LibraryIndex(this._file);

  final File _file;
  final Map<String, String> _byHash = {};
  final Map<String, _Stamp> _bySource = {};
  IOSink? _sink;
  var _opened = false;
  var _closed = false;
  var _appended = false;

  Iterable<String> get destinations => _byHash.values;

  String? destFor(String hash) => _byHash[hash];

  _Stamp? stampFor(String source) => _bySource[source];

  Future<void> open() async {
    if (await _file.exists()) await _load();
    _sink = _file.openWrite(mode: FileMode.append);
    _opened = true;
  }

  Future<void> bind({
    required String hash,
    required String dest,
    required String source,
    required int size,
    required int modifiedMicros,
  }) async {
    final hadHash = _byHash.containsKey(hash);
    _byHash.putIfAbsent(hash, () => dest);
    final storedDest = _byHash[hash] ?? dest;
    final next = _Stamp(hash: hash, size: size, modifiedMicros: modifiedMicros);
    final previous = _bySource[source];
    final same =
        previous != null &&
        previous.hash == hash &&
        previous.size == size &&
        previous.modifiedMicros == modifiedMicros;
    _bySource[source] = next;
    if (!hadHash) {
      await _write({'type': 'file', 'hash': hash, 'dest': storedDest});
    }
    if (!same) {
      await _write({
        'type': 'source',
        'path': source,
        'hash': hash,
        'size': size,
        'modified': modifiedMicros,
      });
    }
  }

  Future<void> close({required bool compact}) async {
    if (!_opened || _closed) return;
    _closed = true;
    final sink = _sink;
    _sink = null;
    if (sink != null) {
      await sink.flush();
      await sink.close();
    }
    if (!compact || !_appended) return;
    try {
      await _compact();
    } on FileSystemException {
      // 追加记录已经落盘，压缩失败下次仍能识别。
    }
  }

  Future<void> _write(Map<String, Object> record) async {
    final sink = _sink;
    if (sink == null) return;
    sink.writeln(jsonEncode(record));
    _appended = true;
    await sink.flush();
  }

  Future<void> _load() async {
    final lines = await _file.readAsLines();
    for (final line in lines) {
      if (line.isEmpty) continue;
      final Object? decoded;
      try {
        decoded = jsonDecode(line);
      } on FormatException {
        continue;
      }
      if (decoded is! Map) continue;
      final type = decoded['type'];
      if (type == 'file') {
        final hash = decoded['hash'];
        final dest = decoded['dest'];
        if (hash is! String || dest is! String) continue;
        if (hash.isEmpty || !_isSafeRelative(dest)) continue;
        _byHash.putIfAbsent(hash, () => dest);
      } else if (type == 'source') {
        final path = decoded['path'];
        final hash = decoded['hash'];
        final size = decoded['size'];
        final modified = decoded['modified'];
        if (path is! String || hash is! String) continue;
        if (path.isEmpty || hash.isEmpty) continue;
        if (size is! int || modified is! int) continue;
        _bySource[path] = _Stamp(
          hash: hash,
          size: size,
          modifiedMicros: modified,
        );
      }
    }
  }

  Future<void> _compact() async {
    final buffer = StringBuffer();
    for (final entry in _byHash.entries) {
      buffer.writeln(
        jsonEncode({'type': 'file', 'hash': entry.key, 'dest': entry.value}),
      );
    }
    for (final entry in _bySource.entries) {
      buffer.writeln(
        jsonEncode({
          'type': 'source',
          'path': entry.key,
          'hash': entry.value.hash,
          'size': entry.value.size,
          'modified': entry.value.modifiedMicros,
        }),
      );
    }
    await _replaceFile(_file, buffer.toString());
  }
}

Future<void> _replaceFile(File target, String contents) async {
  final temporary = File('${target.path}.tmp');
  await temporary.writeAsString(contents, flush: true);
  try {
    await temporary.rename(target.path);
  } on FileSystemException {
    if (await target.exists()) await target.delete();
    await temporary.rename(target.path);
  }
}
