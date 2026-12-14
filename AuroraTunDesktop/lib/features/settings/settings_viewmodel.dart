import 'package:aurora_tun_desktop/features/settings/settings_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final settingsViewModelProvider =
    NotifierProvider<SettingsViewModel, SettingsState>(
      SettingsViewModel.new,
      name: 'settingsViewModelProvider',
    );

/// 设置页展示状态。后续按界面需要补充字段。
class SettingsState {
  const SettingsState();
}

/// 设置页状态与交互入口。
class SettingsViewModel extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    ref.read(settingsModelProvider);
    return const SettingsState();
  }
}
