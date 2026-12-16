import 'dart:io';

import 'package:aurora_tun_desktop/core/files/app_directory.dart';
import 'package:aurora_tun_desktop/core/files/app_paths.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/entities/entities.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/objectbox.g.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// ObjectBox 存储配置。
///
/// 与 [PreferenceKeys] / SharedPreferences 分开：
/// SP 只保存主题、语言、侧边栏等轻量偏好；
/// ObjectBox 负责结构化业务数据，数据库文件位于 [AppDirectory.objectbox]。
abstract final class ObjectBoxConfig {
  /// 沙箱 macOS 应用的 App Group，长度不超过 19。
  ///
  /// 须与 `macos/Runner/*.entitlements` 中的
  /// `com.apple.security.application-groups` 保持一致。
  static const macosApplicationGroup = 'aurora.obx';
}

/// 异步打开 ObjectBox [Store]，由启动流程（`BootstrapModel`）等待其完成。
///
/// 关闭自动重试：失败应交给启动页展示并由用户手动重试。
final objectBoxLoaderProvider = FutureProvider<Store>(
  (ref) async {
    final paths = await ref.watch(appPathsLoaderProvider.future);
    final store = await initObjectBox(
      directory: paths.directoryOf(AppDirectory.objectbox),
    );
    ref.onDispose(() {
      if (!store.isClosed()) {
        store.close();
      }
    });
    return store;
  },
  retry: (_, _) => null,
  name: 'objectBoxLoaderProvider',
);

/// 全局 ObjectBox [Store] 的同步访问入口。
///
/// 仅在启动流程完成后可读。测试中可直接 override。
final objectBoxStoreProvider = Provider<Store>(
  (ref) =>
      ref.watch(objectBoxLoaderProvider).value ??
      (throw StateError('objectBoxStoreProvider 在启动初始化完成前被读取。')),
  name: 'objectBoxStoreProvider',
);

/// 在 [directory] 打开（或创建）ObjectBox 数据库。
Future<Store> initObjectBox({
  required String directory,
  String? macosApplicationGroup,
}) async {
  await Directory(directory).create(recursive: true);

  final store = await openStore(
    directory: directory,
    macosApplicationGroup:
        macosApplicationGroup ??
        (Platform.isMacOS ? ObjectBoxConfig.macosApplicationGroup : null),
  );

  _ensureStoreMeta(store);
  return store;
}

void _ensureStoreMeta(Store store) {
  final box = store.box<StoreMeta>();
  if (box.isEmpty()) {
    box.put(StoreMeta());
  }
}
