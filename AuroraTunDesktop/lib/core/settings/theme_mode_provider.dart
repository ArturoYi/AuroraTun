import 'package:aurora_tun_desktop/core/storage/preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
  name: 'themeModeProvider',
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final raw = ref
        .read(sharedPreferencesProvider)
        .getString(PreferenceKeys.themeMode);
    return ThemeMode.values.asNameMap()[raw] ?? ThemeMode.system;
  }

  /// 先更新内存状态保证 UI 即时响应，写入失败时回滚。
  Future<void> setThemeMode(ThemeMode mode) async {
    final previous = state;
    if (previous == mode) return;
    state = mode;
    try {
      await ref
          .read(sharedPreferencesProvider)
          .setString(PreferenceKeys.themeMode, mode.name);
    } catch (_) {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }
}
