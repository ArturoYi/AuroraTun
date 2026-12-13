import 'package:auto_route/auto_route.dart';
import 'package:aurora_tun_desktop/pages/about_page.dart';
import 'package:aurora_tun_desktop/pages/home_page.dart';

part 'app_router.gr.dart';

@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  static AppRouter instance = AppRouter();

  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: HomeRoute.page, path: '/', initial: true),
    AutoRoute(page: AboutRoute.page, path: '/about'),
  ];
}
