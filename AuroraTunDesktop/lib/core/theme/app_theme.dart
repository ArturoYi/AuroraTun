import 'package:aurora_tun_desktop/core/theme/app_colors.dart';
import 'package:aurora_tun_desktop/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// 应用主题。Splash 与主应用共用，避免切换时闪色。
///
/// 表面从画布到浮层逐级变亮（暗色）或变白（亮色）。强调色在暗色用
/// [AppPalette.accent]，亮色改用更深的 [AppPalette.accentDeep]，保证字色对比度。
abstract final class AppTheme {
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = _scheme(brightness);
    final colors = dark ? AppColors.dark : AppColors.light;
    final snackBackground = dark
        ? scheme.surfaceContainerHighest
        : scheme.inverseSurface;
    final snackForeground = dark ? scheme.onSurface : scheme.onInverseSurface;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [colors],
      scaffoldBackgroundColor: scheme.surface,
      cardColor: scheme.surfaceContainer,
      dividerColor: scheme.outlineVariant,
      hintColor: colors.faint,
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
      ),
      tabBarTheme: TabBarThemeData(indicatorColor: scheme.primary),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 20),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primaryContainer,
        selectionHandleColor: scheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: snackBackground,
        contentTextStyle: TextStyle(color: snackForeground, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      switchTheme: _switchTheme(scheme),
      sliderTheme: _sliderTheme(scheme),
      scrollbarTheme: _scrollbarTheme(scheme),
    );
  }

  static ColorScheme _scheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final primary = dark ? AppPalette.accent : AppPalette.accentDeep;
    final onPrimary = dark ? AppPalette.ink : const Color(0xFFFFFFFF);
    final secondary = dark ? AppPalette.accentSoft : AppPalette.lightSecondary;
    final onSecondary = dark ? AppPalette.ink : const Color(0xFFFFFFFF);

    return ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: dark
          ? AppPalette.darkSelection
          : AppPalette.lightSelection,
      onPrimaryContainer: dark
          ? AppPalette.darkText
          : AppPalette.lightOnSelection,
      primaryFixed: AppPalette.accentFixed,
      primaryFixedDim: AppPalette.accentSoft,
      onPrimaryFixed: AppPalette.onAccentFixed,
      onPrimaryFixedVariant: AppPalette.onAccentFixedVariant,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: dark ? AppPalette.darkElev3 : AppPalette.lightHover,
      onSecondaryContainer: dark ? AppPalette.darkText : AppPalette.lightText,
      tertiary: secondary,
      onTertiary: onSecondary,
      tertiaryContainer: dark ? AppPalette.darkElev3 : AppPalette.lightHover,
      onTertiaryContainer: dark ? AppPalette.darkText : AppPalette.lightText,
      error: dark ? AppPalette.dangerDark : AppPalette.dangerLight,
      onError: dark ? AppPalette.ink : const Color(0xFFFFFFFF),
      errorContainer: dark
          ? AppPalette.dangerContainerDark
          : AppPalette.dangerContainerLight,
      onErrorContainer: dark ? AppPalette.darkText : AppPalette.dangerLight,
      surface: dark ? AppPalette.darkCanvas : AppPalette.lightCanvas,
      onSurface: dark ? AppPalette.darkText : AppPalette.lightText,
      onSurfaceVariant: dark ? AppPalette.darkDim : AppPalette.lightDim,
      surfaceDim: dark ? AppPalette.darkBottom : AppPalette.lightPressed,
      surfaceBright: dark ? AppPalette.darkBright : AppPalette.lightRaised,
      surfaceContainerLowest: dark
          ? AppPalette.darkBottom
          : AppPalette.lightRaised,
      surfaceContainerLow: dark
          ? AppPalette.darkSidebar
          : AppPalette.lightRaised,
      surfaceContainer: dark ? AppPalette.darkElev1 : AppPalette.lightRaised,
      surfaceContainerHigh: dark ? AppPalette.darkElev2 : AppPalette.lightHover,
      surfaceContainerHighest: dark
          ? AppPalette.darkElev3
          : AppPalette.lightPressed,
      outline: dark ? AppPalette.darkLineStrong : AppPalette.lightLineStrong,
      outlineVariant: dark ? AppPalette.darkLine : AppPalette.lightLine,
      shadow: const Color(0xFF000000),
      scrim: const Color(0xB3000000),
      inverseSurface: dark ? AppPalette.darkText : AppPalette.lightText,
      onInverseSurface: dark ? AppPalette.lightText : AppPalette.darkText,
      inversePrimary: dark ? AppPalette.accentDeep : AppPalette.accent,
      surfaceTint: const Color(0x00000000),
    );
  }

  static SwitchThemeData _switchTheme(ColorScheme scheme) {
    final dark = scheme.brightness == Brightness.dark;
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        if (dark || selected) return const Color(0xFFFFFFFF);
        return scheme.onSurfaceVariant;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return scheme.primary;
        return scheme.surfaceContainerHighest;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Color(0x00000000)),
    );
  }

  static SliderThemeData _sliderTheme(ColorScheme scheme) {
    final dark = scheme.brightness == Brightness.dark;
    return SliderThemeData(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.surfaceContainerHighest,
      thumbColor: dark ? const Color(0xFFFFFFFF) : scheme.primary,
      overlayColor: scheme.primary.withValues(alpha: 0.12),
    );
  }

  static ScrollbarThemeData _scrollbarTheme(ColorScheme scheme) {
    return ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll<double>(8),
      radius: const Radius.circular(8),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        final active =
            states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.dragged);
        return scheme.onSurface.withValues(alpha: active ? 0.22 : 0.12);
      }),
    );
  }
}
