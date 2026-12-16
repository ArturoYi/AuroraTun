import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// 一种文件格式的描述：扩展名、MIME 与文件头特征。
///
/// 与路径管理无关，可单独用于校验、过滤文件选择器等场景。
abstract interface class FileFormat {
  /// 小写、不带点的扩展名，第一个为规范扩展名。
  List<String> get extensions;

  String get mimeType;

  /// 判断文件头是否符合该格式；[header] 可能短于 [FileFormatRegistry.headerLength]。
  bool matchesHeader(Uint8List header);
}

/// 一组同类格式的识别入口。
final class FileFormatRegistry<T extends FileFormat> {
  const FileFormatRegistry(this.formats, {this.headerLength = 64});

  final List<T> formats;

  /// 识别时读取的文件头字节数。
  final int headerLength;

  /// 供文件选择器使用的扩展名白名单。
  List<String> get allExtensions => [
    for (final format in formats) ...format.extensions,
  ];

  T? byExtension(String path) {
    final extension = _extensionOf(path);
    if (extension.isEmpty) return null;
    for (final format in formats) {
      if (format.extensions.contains(extension)) return format;
    }
    return null;
  }

  T? byHeader(Uint8List header) {
    for (final format in formats) {
      if (format.matchesHeader(header)) return format;
    }
    return null;
  }

  /// 以文件头为准识别格式；文件头无法判断时退回扩展名。
  ///
  /// 多个格式共享容器（如 Ogg）时，优先选择与扩展名一致的那个。
  Future<T?> detect(String path) async {
    final header = await _readHeader(path);
    final candidates = formats.where((f) => f.matchesHeader(header)).toList();
    if (candidates.isEmpty) return byExtension(path);

    final extension = _extensionOf(path);
    return candidates.firstWhere(
      (f) => f.extensions.contains(extension),
      orElse: () => candidates.first,
    );
  }

  Future<Uint8List> _readHeader(String path) async {
    final file = await File(path).open();
    try {
      return await file.read(headerLength);
    } finally {
      await file.close();
    }
  }

  static String _extensionOf(String path) {
    final extension = p.extension(path).toLowerCase();
    return extension.isEmpty ? '' : extension.substring(1);
  }
}

/// 文件头匹配工具。
abstract final class HeaderBytes {
  static bool startsWith(Uint8List header, List<int> magic, [int offset = 0]) {
    if (header.length < offset + magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (header[offset + i] != magic[i]) return false;
    }
    return true;
  }

  static bool ascii(Uint8List header, String magic, [int offset = 0]) =>
      startsWith(header, magic.codeUnits, offset);
}
