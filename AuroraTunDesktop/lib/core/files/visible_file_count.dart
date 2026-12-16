import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 统计 [root] 下的文件数量，包含子目录。
///
/// 名称以 `.` 开头的文件和目录不计入，缓存索引和复制临时文件因此会被跳过。
/// 不跟随符号链接。目录不存在时返回 0。
Future<int> countVisibleFiles(String root) async {
  final directory = Directory(root);
  if (!await directory.exists()) return 0;

  var count = 0;
  await for (final entity in directory.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File) continue;
    if (_isHidden(root, entity.path)) continue;
    count++;
  }
  return count;
}

/// 先给出当前数量，再在目录变化后重新统计。
///
/// 复制时每个文件都会触发一次文件系统事件。这里把短时间内的事件合成一次
/// 全量计数，避免按事件加减造成漏计或重复计数。
Stream<int> watchVisibleFileCount(
  String root, {
  Duration debounce = const Duration(milliseconds: 200),
}) {
  final controller = StreamController<int>();
  final session = _CountSession(root, debounce, controller);
  controller.onListen = () => unawaited(session.start());
  controller.onCancel = session.close;
  return controller.stream;
}

bool _isHidden(String root, String path) {
  final relative = p.relative(path, from: root);
  return p.split(relative).any((part) => part.startsWith('.'));
}

class _CountSession {
  _CountSession(this.root, this.debounce, this.controller);

  final String root;
  final Duration debounce;
  final StreamController<int> controller;

  StreamSubscription<FileSystemEvent>? _subscription;
  Timer? _debounceTimer;
  var _closed = false;
  var _generation = 0;

  Future<void> start() async {
    final directory = Directory(root);
    try {
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
    } on FileSystemException {
      _emit(0);
      return;
    }
    if (_closed) return;
    await _publish();
    if (_closed) return;
    _subscription = directory
        .watch(recursive: true)
        .listen(
          (_) => _schedule(),
          onError: (Object _, StackTrace _) => _schedule(),
        );
  }

  void close() {
    _closed = true;
    _generation++;
    _debounceTimer?.cancel();
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }

  void _schedule() {
    if (_closed) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () {
      unawaited(_publish());
    });
  }

  Future<void> _publish() async {
    final ticket = ++_generation;
    final int count;
    try {
      count = await countVisibleFiles(root);
    } on FileSystemException {
      return;
    }
    if (_closed || ticket != _generation) return;
    _emit(count);
  }

  void _emit(int count) {
    if (_closed || controller.isClosed) return;
    controller.add(count);
  }
}
