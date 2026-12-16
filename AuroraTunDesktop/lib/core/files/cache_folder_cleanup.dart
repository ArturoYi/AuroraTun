import 'dart:io';

import 'package:aurora_tun_desktop/core/files/file_extension.dart';
import 'package:aurora_tun_desktop/core/files/library_copy.dart';
import 'package:path/path.dart' as p;

/// 删除缓存目录里扩展名不受支持的文件。
///
/// 启动时等待它完成，界面看到的数量已经是清理后的。
/// 去重索引保留。复制临时目录整棵删除。
/// 文件删掉后，已经没有内容的子目录也去掉。
/// 不跟随符号链接。目录不存在时直接返回。
Future<void> deleteUnsupportedCacheFiles(String root) async {
  final directory = Directory(root);
  if (!await directory.exists()) return;

  await _deleteTree(Directory(p.join(root, libraryCopyTempDirectoryName)));

  final pending = <FileSystemEntity>[];
  await for (final entity in directory.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is Directory) continue;
    if (!_shouldDelete(root, entity.path)) continue;
    pending.add(entity);
  }

  for (final entity in pending) {
    try {
      await entity.delete();
    } on FileSystemException {
      // 单个文件删不掉时继续处理其余文件，下次启动再试。
    }
  }

  await _pruneEmptyDirectories(directory);
}

bool _shouldDelete(String root, String path) {
  final relative = p.normalize(p.relative(path, from: root));
  if (relative.isEmpty || relative == '.' || p.isAbsolute(relative)) {
    return false;
  }
  final parts = p.split(relative);
  if (parts.contains('..')) return false;
  if (relative == libraryIndexFileName ||
      relative == '$libraryIndexFileName.tmp') {
    return false;
  }
  if (parts.contains(libraryCopyTempDirectoryName)) return true;
  return !isSupportedLibraryFile(path);
}

Future<void> _deleteTree(Directory directory) async {
  if (!await directory.exists()) return;
  try {
    await directory.delete(recursive: true);
  } on FileSystemException {
    // 临时目录删不掉时，后面还会按文件再删一遍。
  }
}

Future<void> _pruneEmptyDirectories(Directory root) async {
  final directories = <Directory>[];
  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (entity is Directory) directories.add(entity);
  }
  directories.sort(
    (a, b) => p.split(b.path).length.compareTo(p.split(a.path).length),
  );
  for (final directory in directories) {
    try {
      if (await directory.list(followLinks: false).isEmpty) {
        await directory.delete();
      }
    } on FileSystemException {
      // 目录仍被占用时留到下次启动。
    }
  }
}
