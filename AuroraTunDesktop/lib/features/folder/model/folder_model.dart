import 'package:aurora_tun_desktop/core/files/folder_picker.dart';
import 'package:aurora_tun_desktop/core/files/library_copy.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/user_setting_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final folderModelProvider = Provider<FolderModel>(
  FolderModel.new,
  name: 'folderModelProvider',
);

/// 文件夹功能的数据与业务操作。
class FolderModel {
  const FolderModel(this._ref);

  final Ref _ref;

  /// 打开目录选择框，并把选中的目录写入用户设置。
  ///
  /// 用户取消时返回 `null`。对话框失败时抛出 [FolderPickerException]。
  Future<String?> selectFolder() async {
    final path = await _ref.read(folderPickerProvider).pick();
    if (path == null) return null;
    _ref.read(userSettingStoreProvider).addFolder(path);
    return path;
  }

  /// 把 [source] 中受支持的文件复制到 [destination]。
  ///
  /// 在后台 Isolate 中执行，并通过流报告进度。
  Stream<LibraryCopyUpdate> copySupportedFiles({
    required String source,
    required String destination,
  }) {
    return copySupportedLibraryInBackground(
      sourceDirectory: source,
      destinationDirectory: destination,
    );
  }
}
