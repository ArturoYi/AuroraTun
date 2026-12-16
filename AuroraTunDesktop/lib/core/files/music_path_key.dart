import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// 曲目是否已经入库，只看这个键。
///
/// 键是规范化路径的 MD5（32 位小写十六进制），不是文件内容。
/// 同一路径再次扫描时直接跳过，不再打开文件。
/// macOS 和 Windows 先把大小写和分隔符折成同一种写法，
/// 避免同一文件因为路径拼法不同被读两次。
String musicPathKey(String path) {
  return md5.convert(utf8.encode(canonicalMusicPath(path))).toString();
}

String canonicalMusicPath(String path) {
  var normalized = p.normalize(path.trim());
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
