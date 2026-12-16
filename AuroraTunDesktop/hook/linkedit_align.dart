import 'dart:io';
import 'dart:typed_data';

const _mhMagic64 = 0xFEEDFACF;
const _lcSymtab = 0x2;
const _lcDysymtab = 0xB;
const _lcCodeSignature = 0x1D;

/// 把 Mach-O 动态库的符号字符串表对齐到 8 字节。
///
/// macOS 的 dyld 会拒绝 `stroff` 未按 8 字节对齐的库，报错
/// `mis-aligned LINKEDIT string pool`。当前链接器在间接符号个数为奇数时
/// 会把字符串表放在 4 字节边界上。字符串表前面紧挨着间接符号表，后面通常
/// 有一段把代码签名垫到 16 字节的空隙。这里把字符串表向后挪进这段空隙，
/// 并多记一个间接符号，让两段数据仍然首尾相接，这样 `install_name_tool`
/// 之后仍能处理这个文件。
///
/// 已经对齐、或不是 64 位 Mach-O 时返回 `false`。
Future<bool> alignMachOLinkeditStringPool(File file) async {
  final bytes = Uint8List.fromList(await file.readAsBytes());
  if (!_alignStringPool(bytes)) return false;
  await file.writeAsBytes(bytes, flush: true);
  if (!Platform.isMacOS) {
    throw StateError('修正了 ${file.path} 的 LINKEDIT，但当前系统没有 codesign');
  }
  final result = await Process.run('codesign', [
    '--force',
    '--sign',
    '-',
    file.path,
  ]);
  if (result.exitCode != 0) {
    final stderrText = (result.stderr as Object?)?.toString() ?? '';
    throw StateError('无法为 ${file.path} 重新签名：$stderrText');
  }
  return true;
}

/// 对齐这些目录里本包产出的 `librust_lib_aurora_tun.dylib`。
///
/// Cargo 可能把产物写到钩子输出目录，也可能写到 `CARGO_TARGET_DIR`。
/// 打包用的是后者（如果设置了）。两条路径都要处理。
Future<void> alignRustLibraries(Iterable<Directory> roots) async {
  final seen = <String>{};
  for (final root in roots) {
    if (!root.existsSync()) continue;
    await for (final entity in root.list(recursive: true)) {
      if (entity is! File) continue;
      if (!entity.path.endsWith('librust_lib_aurora_tun.dylib')) continue;
      final resolved = entity.resolveSymbolicLinksSync();
      if (!seen.add(resolved)) continue;
      final changed = await alignMachOLinkeditStringPool(entity);
      if (changed) {
        stderr.writeln('已对齐 LINKEDIT 字符串表：${entity.path}');
      }
    }
  }
}

bool _alignStringPool(Uint8List bytes) {
  if (bytes.length < 32) return false;
  final data = ByteData.sublistView(bytes);
  if (data.getUint32(0, Endian.little) != _mhMagic64) return false;

  final header = _MachOHeader.read(data);
  final stroff = header.stroff;
  if (stroff == 0) return false;
  final pad = (8 - stroff % 8) % 8;
  if (pad == 0) return false;
  if (pad % 4 != 0) {
    throw StateError('符号字符串表偏移 $stroff 无法用间接符号表补齐');
  }

  final codesig = header.codeSignatureOffset;
  final stringEnd = stroff + header.strsize;
  if (codesig == null || codesig < stringEnd) {
    throw StateError('动态库没有位于字符串表之后的代码签名，无法对齐 LINKEDIT');
  }
  final gap = codesig - stringEnd;
  if (gap < pad) {
    throw StateError('代码签名前的空隙只有 $gap 字节，不够把字符串表移动 $pad 字节');
  }

  final strings = Uint8List.fromList(bytes.sublist(stroff, stringEnd));
  bytes.fillRange(stroff, stroff + pad, 0);
  bytes.setRange(stroff + pad, stroff + pad + strings.length, strings);
  data.setUint32(header.stroffField, stroff + pad, Endian.little);
  data.setUint32(
    header.indirectCountField,
    header.indirectCount + pad ~/ 4,
    Endian.little,
  );
  return true;
}

class _MachOHeader {
  _MachOHeader({
    required this.stroffField,
    required this.stroff,
    required this.strsize,
    required this.indirectCountField,
    required this.indirectCount,
    required this.codeSignatureOffset,
  });

  final int stroffField;
  final int stroff;
  final int strsize;
  final int indirectCountField;
  final int indirectCount;
  final int? codeSignatureOffset;

  static _MachOHeader read(ByteData data) {
    final commandCount = data.getUint32(16, Endian.little);
    var offset = 32;
    int? stroffField;
    int? stroff;
    int? strsize;
    int? indirectCountField;
    int? indirectCount;
    int? codeSignatureOffset;

    for (var index = 0; index < commandCount; index++) {
      final command = data.getUint32(offset, Endian.little);
      final size = data.getUint32(offset + 4, Endian.little);
      if (command == _lcSymtab) {
        stroffField = offset + 16;
        stroff = data.getUint32(stroffField, Endian.little);
        strsize = data.getUint32(offset + 20, Endian.little);
      } else if (command == _lcDysymtab) {
        indirectCountField = offset + 60;
        indirectCount = data.getUint32(indirectCountField, Endian.little);
      } else if (command == _lcCodeSignature) {
        codeSignatureOffset = data.getUint32(offset + 8, Endian.little);
      }
      offset += size;
    }

    if (stroffField == null ||
        stroff == null ||
        strsize == null ||
        indirectCountField == null ||
        indirectCount == null) {
      throw StateError('Mach-O 缺少符号表，无法对齐 LINKEDIT');
    }
    return _MachOHeader(
      stroffField: stroffField,
      stroff: stroff,
      strsize: strsize,
      indirectCountField: indirectCountField,
      indirectCount: indirectCount,
      codeSignatureOffset: codeSignatureOffset,
    );
  }
}
