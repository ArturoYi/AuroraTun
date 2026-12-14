import 'package:aurora_tun_desktop/core/router/app_router.dart';
import 'package:aurora_tun_desktop/core/settings/sidebar_provider.dart';
import 'package:aurora_tun_desktop/core/storage/preferences.dart';
import 'package:aurora_tun_desktop/features/shell/app_shell_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Future<SharedPreferencesWithCache> _createPreferences() {
  return SharedPreferencesWithCache.create(
    cacheOptions: SharedPreferencesWithCacheOptions(
      allowList: PreferenceKeys.all,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  tearDown(() {
    SharedPreferencesAsyncPlatform.instance = null;
  });

  test(
    'sidebar collapsed state defaults to expanded and persists on toggle',
    () async {
      final prefs = await _createPreferences();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(sidebarCollapsedProvider), isFalse);

      await container.read(sidebarCollapsedProvider.notifier).toggle();
      expect(container.read(sidebarCollapsedProvider), isTrue);
      expect(prefs.getBool(PreferenceKeys.sidebarCollapsed), isTrue);

      await container.read(sidebarCollapsedProvider.notifier).toggle();
      expect(container.read(sidebarCollapsedProvider), isFalse);
      expect(prefs.getBool(PreferenceKeys.sidebarCollapsed), isFalse);
    },
  );

  testWidgets('sidebar toggles between expanded and collapsed widths', (
    tester,
  ) async {
    final prefs = await _createPreferences();
    final router = AppRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(routerConfig: router.config()),
      ),
    );
    await tester.pumpAndSettle();

    final sidebar = find.byKey(AppShellView.sidebarKey);
    expect(sidebar, findsOneWidget);
    expect(tester.getSize(sidebar).width, 200);
    expect(find.byTooltip('首页'), findsNothing);

    await tester.tap(find.byKey(AppShellView.sidebarToggleKey));
    await tester.pumpAndSettle();

    expect(tester.getSize(sidebar).width, 72);
    expect(find.byTooltip('首页'), findsOneWidget);
    expect(prefs.getBool(PreferenceKeys.sidebarCollapsed), isTrue);

    await tester.tap(find.byKey(AppShellView.sidebarToggleKey));
    await tester.pumpAndSettle();

    expect(tester.getSize(sidebar).width, 200);
    expect(find.byTooltip('首页'), findsNothing);
  });
}
