import 'package:aurora_tun_desktop/core/router/app_router.dart';
import 'package:aurora_tun_desktop/core/settings/locale_provider.dart';
import 'package:aurora_tun_desktop/core/settings/theme_mode_provider.dart';
import 'package:aurora_tun_desktop/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  final _appRouter = AppRouter();

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocales.supported,
      localeListResolutionCallback: AppLocales.resolveList,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _appRouter.config(),
    );
  }
}
