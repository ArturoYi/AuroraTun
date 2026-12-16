import 'dart:io';

import 'package:aurora_tun_desktop/core/files/file_extension.dart';
import 'package:path/path.dart' as p;

/// 列出 [root] 下的音频文件，包含子目录。
///
/// 只保留 [supportedAudioExtension]。歌词和点开头的缓存索引不在其中。
/// 不跟随符号链接。目录不存在时返回空列表。
Future<List<String>> listAudioFiles(String root) async {
  final directory = Directory(root);
  if (!await directory.exists()) return const [];

  final files = <String>[];
  await for (final entity in directory.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File) continue;
    if (_isHidden(root, entity.path)) continue;
    final extension = p.extension(entity.path).toLowerCase();
    if (!supportedAudioExtension.contains(extension)) continue;
    files.add(entity.path);
  }
  return files;
}

bool _isHidden(String root, String path) {
  final relative = p.relative(path, from: root);
  return p.split(relative).any((part) => part.startsWith('.'));
}
