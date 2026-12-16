import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final folderPickerProvider = Provider<FolderPicker>(
  (ref) => const FolderPicker(),
  name: 'folderPickerProvider',
);

/// 系统目录选择框。
///
/// 业务代码通过这里选目录，不直接使用 `file_picker`。
class FolderPicker {
  const FolderPicker();

  /// 打开目录选择框，返回选中的绝对路径。
  ///
  /// 用户取消时返回 `null`。对话框打不开时抛出 [FolderPickerException]。
  Future<String?> pick({String? dialogTitle, String? initialDirectory}) async {
    final Uri? uri;
    try {
      uri = await FilePicker.pickDirectory(
        dialogTitle: dialogTitle,
        initialDirectory: initialDirectory,
      );
    } on PlatformException catch (error) {
      final message = error.message;
      throw FolderPickerException(
        message == null || message.isEmpty ? '无法打开文件夹选择框' : message,
      );
    } on UnimplementedError {
      throw const FolderPickerException('当前平台不能选择文件夹');
    }
    if (uri == null) return null;
    if (!uri.isScheme('file')) {
      throw const FolderPickerException('所选文件夹不是本地路径');
    }
    return uri.toFilePath();
  }
}

class FolderPickerException implements Exception {
  const FolderPickerException(this.message);

  final String message;

  @override
  String toString() => message;
}
