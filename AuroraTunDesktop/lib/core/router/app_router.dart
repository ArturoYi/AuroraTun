import 'package:aurora_tun_desktop/features/folder/view/folder_view.dart';
import 'package:aurora_tun_desktop/features/music/view/music_view.dart';
import 'package:auto_route/auto_route.dart';
import 'package:aurora_tun_desktop/features/home/home_view.dart';
import 'package:aurora_tun_desktop/features/settings/settings_view.dart';
import 'package:aurora_tun_desktop/features/shell/app_shell_view.dart';

part 'app_router.gr.dart';

@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  static AppRouter instance = AppRouter();

  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: AppShellViewRoute.page,
      path: '/',
      initial: true,
      children: [
        AutoRoute(page: HomeViewRoute.page, path: '', initial: true),
        AutoRoute(page: SettingsViewRoute.page, path: 'settings'),
        AutoRoute(page: MusicViewRoute.page, path: 'music'),
        AutoRoute(page: FolderViewRoute.page, path: 'folder'),
      ],
    ),
  ];
}
