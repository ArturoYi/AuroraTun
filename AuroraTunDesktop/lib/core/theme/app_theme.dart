import 'package:material_ui/material_ui.dart';

/// 应用主题，Splash 与主应用共用，避免切换时闪色。
abstract final class AppTheme {
  static const _seedColor = Colors.deepPurple;

  static final light = ThemeData(colorScheme: .fromSeed(seedColor: _seedColor));

  static final dark = ThemeData(
    colorScheme: .fromSeed(seedColor: _seedColor, brightness: Brightness.dark),
  );
}
