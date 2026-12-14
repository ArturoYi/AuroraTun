import 'package:aurora_tun_desktop/features/settings/settings_viewmodel.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar_area.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 设置页视图。只负责展示 [settingsViewModelProvider] 的状态，交互交给 ViewModel。
@RoutePage(name: 'SettingsViewRoute')
class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsViewModelProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24 + WindowTopBarArea.height,
        24,
        24,
      ),
      child: Text('设置', style: Theme.of(context).textTheme.headlineSmall),
    );
  }
}
