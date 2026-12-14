import 'package:aurora_tun_desktop/core/storage/preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 侧边栏是否处于收起状态；`false` 表示展开（默认）。
///
/// 放在 core/settings 下，与其他 UI 偏好（主题、语言）保持一致：
/// 状态推进 UI，同时写入 SharedPreferences，重启后保留用户的选择。
final sidebarCollapsedProvider =
    NotifierProvider<SidebarCollapsedNotifier, bool>(
      SidebarCollapsedNotifier.new,
      name: 'sidebarCollapsedProvider',
    );

class SidebarCollapsedNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref
            .read(sharedPreferencesProvider)
            .getBool(PreferenceKeys.sidebarCollapsed) ??
        false;
  }

  /// 先更新内存状态保证 UI 即时响应，写入失败时回滚。
  Future<void> setCollapsed(bool collapsed) async {
    final previous = state;
    if (previous == collapsed) return;
    state = collapsed;
    try {
      await ref
          .read(sharedPreferencesProvider)
          .setBool(PreferenceKeys.sidebarCollapsed, collapsed);
    } catch (_) {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }

  Future<void> toggle() => setCollapsed(!state);
}
