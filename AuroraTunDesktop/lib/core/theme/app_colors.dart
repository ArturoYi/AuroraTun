import 'package:aurora_tun_desktop/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// [ColorScheme] 之外的播放器色：辅助文字、品牌渐变、状态色。
///
/// 成功与警告只用于小面积状态（同步、扫描），不进入主视觉。
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.faint,
    required this.gradientStart,
    required this.gradientEnd,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
  });

  /// 说明、占位、分组标签。
  final Color faint;

  final Color gradientStart;
  final Color gradientEnd;

  final Color success;
  final Color onSuccess;
  final Color successContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;

  /// 135° 同色相渐变，用于标志、进度和主按钮。
  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  static const dark = AppColors(
    faint: AppPalette.darkFaint,
    gradientStart: AppPalette.accent,
    gradientEnd: AppPalette.accentSoft,
    success: AppPalette.successDark,
    onSuccess: AppPalette.ink,
    successContainer: AppPalette.successContainerDark,
    warning: AppPalette.warningDark,
    onWarning: AppPalette.ink,
    warningContainer: AppPalette.warningContainerDark,
  );

  static const light = AppColors(
    faint: AppPalette.lightFaint,
    gradientStart: AppPalette.accentDeep,
    gradientEnd: AppPalette.accent,
    success: AppPalette.successLight,
    onSuccess: Color(0xFFFFFFFF),
    successContainer: AppPalette.successContainerLight,
    warning: AppPalette.warningLight,
    onWarning: Color(0xFFFFFFFF),
    warningContainer: AppPalette.warningContainerLight,
  );

  static AppColors of(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>();
    assert(colors != null, 'AppColors 未挂到 ThemeData.extensions');
    return colors!;
  }

  @override
  AppColors copyWith({
    Color? faint,
    Color? gradientStart,
    Color? gradientEnd,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
  }) {
    return AppColors(
      faint: faint ?? this.faint,
      gradientStart: gradientStart ?? this.gradientStart,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      faint: Color.lerp(faint, other.faint, t)!,
      gradientStart: Color.lerp(gradientStart, other.gradientStart, t)!,
      gradientEnd: Color.lerp(gradientEnd, other.gradientEnd, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
    );
  }
}
