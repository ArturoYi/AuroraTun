import 'package:aurora_tun_desktop/core/native/native_window.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar_area.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpTopBar(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: WindowTopBarArea(),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test('parses Windows build numbers from version strings', () {
    expect(NativeWindow.parseWindowsBuildNumber('10.0.22631'), 22631);
    expect(NativeWindow.parseWindowsBuildNumber('10.0.19045'), 19045);
    expect(
      NativeWindow.parseWindowsBuildNumber('"Windows 11 Pro" 10.0 (Build 22631)'),
      22631,
    );
    expect(
      NativeWindow.parseWindowsBuildNumber('"Windows 10 Pro" 10.0 (Build 19045)'),
      19045,
    );
    expect(NativeWindow.parseWindowsBuildNumber(null), isNull);
    expect(NativeWindow.parseWindowsBuildNumber(''), isNull);
  });

  test('resolves title bar height by platform and Windows version', () {
    expect(
      NativeWindow.resolveTitleBarHeight(platform: TargetPlatform.macOS),
      28,
    );
    expect(
      NativeWindow.resolveTitleBarHeight(
        platform: TargetPlatform.windows,
        windowsBuildNumber: 22631,
      ),
      32,
    );
    expect(
      NativeWindow.resolveTitleBarHeight(
        platform: TargetPlatform.windows,
        windowsBuildNumber: 22000,
      ),
      32,
    );
    expect(
      NativeWindow.resolveTitleBarHeight(
        platform: TargetPlatform.windows,
        windowsBuildNumber: 19045,
      ),
      28,
    );
    expect(
      NativeWindow.resolveTitleBarHeight(
        platform: TargetPlatform.windows,
        windowsVersion: '"Windows 11 Home" 10.0',
      ),
      32,
    );
    expect(
      NativeWindow.resolveTitleBarHeight(
        platform: TargetPlatform.windows,
        windowsVersion: '"Windows 10 Pro" 10.0',
      ),
      28,
    );
  });

  testWidgets('macOS title bar uses the standard 28pt height', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await pumpTopBar(tester);

    expect(WindowTopBarArea.height, 28);
    expect(tester.getSize(find.byType(WindowTopBarArea)).height, 28);
    expect(find.byKey(WindowTopBarArea.minimizeKey), findsNothing);
  });

  testWidgets('Windows title bar height follows the host Windows version', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await pumpTopBar(tester);

    final expected = NativeWindow.titleBarHeight;
    expect(WindowTopBarArea.height, expected);
    expect(tester.getSize(find.byType(WindowTopBarArea)).height, expected);
    expect(
      tester.getSize(find.byKey(WindowTopBarArea.minimizeKey)).height,
      expected,
    );
    expect(expected, anyOf(28, 32));
  });
}
