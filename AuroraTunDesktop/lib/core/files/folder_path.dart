import 'package:path/path.dart' as p;

/// 整理成可比较的绝对路径。空路径或相对路径抛出 [ArgumentError]。
///
/// 去掉末尾分隔符，并解析 `.` 与 `..`。根路径（`/`、`C:\`）保持不变。
String normalizeFolder(String folder) {
  final trimmed = folder.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError.value(folder, 'folder', '目录不能为空');
  }
  if (!p.isAbsolute(trimmed)) {
    throw ArgumentError.value(folder, 'folder', '必须是绝对路径');
  }

  var normalized = p.normalize(trimmed);
  final root = p.rootPrefix(normalized);
  while (normalized.length > root.length && normalized.endsWith(p.separator)) {
    normalized = normalized.substring(
      0,
      normalized.length - p.separator.length,
    );
  }
  return normalized;
}
