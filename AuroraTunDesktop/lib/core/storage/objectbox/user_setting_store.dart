import 'package:aurora_tun_desktop/core/files/folder_path.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/entities/entities.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/objectbox.g.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/objectbox_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// 用户设置的同步访问入口。
///
/// 仅在启动流程完成后可读。测试中可 override [objectBoxStoreProvider]。
final userSettingStoreProvider = Provider<UserSettingStore>(
  (ref) => UserSettingStore(ref.watch(objectBoxStoreProvider)),
  name: 'userSettingStoreProvider',
);

/// 读写唯一的 [UserSetting]。
///
/// 用户每选择一个新目录，调用 [addFolder] 追加到 [folders]。
/// 规范化后相同的路径不会重复写入。
final class UserSettingStore {
  UserSettingStore(this._store);

  final Store _store;

  Box<UserSetting> get _box => _store.box<UserSetting>();

  /// 已保存的目录，按选择顺序。还没有设置时为空列表。
  List<String> get folders {
    final setting = _box.get(UserSetting.singletonId);
    if (setting == null) return const [];
    return List.unmodifiable(setting.folders);
  }

  /// 把用户新选择的目录追加进 [UserSetting.folders]。
  ///
  /// [folder] 必须是绝对路径。末尾分隔符和 `.`、`..` 会先被规范化。
  /// 列表里已经有同一目录时不写入，直接返回当前列表。
  List<String> addFolder(String folder) {
    final normalized = normalizeFolder(folder);
    return _store.runInTransaction(TxMode.write, () {
      final setting =
          _box.get(UserSetting.singletonId) ??
          UserSetting(id: UserSetting.singletonId);
      final alreadySaved = setting.folders.any(
        (existing) => p.equals(existing, normalized),
      );
      if (!alreadySaved) {
        setting.folders = [...setting.folders, normalized];
        _box.put(setting);
      }
      return List<String>.unmodifiable(setting.folders);
    });
  }
}
