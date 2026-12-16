import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 所有 SharedPreferences 键的唯一来源。
///
/// 仅用于主题、语言、侧边栏等轻量偏好。结构化业务数据请使用
/// `lib/core/storage/objectbox` 中的 ObjectBox 存储。
///
/// 新增键必须登记在这里：[all] 同时作为缓存的 allowList，
/// 未登记的键读写会抛出 [ArgumentError]。
abstract final class PreferenceKeys {
  static const themeMode = 'settings.theme_mode';
  static const locale = 'settings.locale';
  static const sidebarCollapsed = 'settings.sidebar_collapsed';

  static const Set<String> all = {themeMode, locale, sidebarCollapsed};
}

/// 异步加载 [SharedPreferencesWithCache]，由启动流程（`BootstrapModel`）等待其完成。
///
/// 关闭自动重试：失败应交给启动页展示并由用户手动重试。
final preferencesLoaderProvider = FutureProvider<SharedPreferencesWithCache>(
  (ref) => initPreferences(),
  retry: (_, _) => null,
  name: 'preferencesLoaderProvider',
);

/// 全局 [SharedPreferencesWithCache] 实例的同步访问入口。
///
/// 仅在启动流程完成后可读，这样依赖它的 Notifier 可以同步读取，
/// 主应用首帧即拿到持久化的主题/语言。测试中可直接 override。
final sharedPreferencesProvider = Provider<SharedPreferencesWithCache>(
  (ref) =>
      ref.watch(preferencesLoaderProvider).value ??
      (throw StateError('sharedPreferencesProvider 在启动初始化完成前被读取。')),
  name: 'sharedPreferencesProvider',
);

Future<SharedPreferencesWithCache> initPreferences() {
  return SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: PreferenceKeys.all,
    ),
  );
}
