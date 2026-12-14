import 'package:aurora_tun_desktop/features/home/home_viewmodel.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar_area.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 首页视图。只负责展示 [homeViewModelProvider] 的状态，交互交给 ViewModel。
@RoutePage(name: 'HomeViewRoute')
class HomeView extends ConsumerWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(homeViewModelProvider);
    return Container(
      color: Colors.red,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24 + WindowTopBarArea.height,
          24,
          24,
        ),
        child: Text('首页', style: Theme.of(context).textTheme.headlineSmall),
      ),
    );
  }
}
