import 'package:material_ui/material_ui.dart';

/// 稿面色板。界面取色走 [ColorScheme] 与 [AppColors]，这里只放原始色值。
///
/// 主色相锁定为 247°（`#8B7CFF`）。稿里的粉紫渐变收成同色相明暗渐变；
/// 专辑封面的多色渐变属于内容，不属于主题。
abstract final class AppPalette {
  /// 暗色上的强调色，也是品牌色。
  static const accent = Color(0xFF8B7CFF);

  /// 同一色相的深一档，用作亮色文字、图标和按钮底。
  static const accentDeep = Color(0xFF5B4AD4);

  /// 同一色相的浅一档，用作暗色渐变终点和次强调。
  static const accentSoft = Color(0xFFB7AEFF);

  /// 压在高亮强调色上的深色字。
  static const ink = Color(0xFF16141F);

  static const accentFixed = Color(0xFFE6E1FF);
  static const onAccentFixed = Color(0xFF1C1638);
  static const onAccentFixedVariant = Color(0xFF4C3EC0);

  static const darkCanvas = Color(0xFF0B0B0F);
  static const darkSidebar = Color(0xFF0F0F15);
  static const darkElev1 = Color(0xFF14141C);
  static const darkElev2 = Color(0xFF1B1B25);
  static const darkElev3 = Color(0xFF23232F);
  static const darkBottom = Color(0xFF07070B);
  static const darkBright = Color(0xFF2A2A38);
  static const darkText = Color(0xFFF3F3F7);
  static const darkDim = Color(0xFF9B9BAA);

  /// 稿面 `#636372` 在卡片上对比度不足 4.5:1，提到这一档。
  static const darkFaint = Color(0xFF7E7E90);
  static const darkLine = Color(0xFF2A2A34);
  static const darkLineStrong = Color(0xFF3A3A48);
  static const darkSelection = Color(0xFF272540);

  static const lightCanvas = Color(0xFFF4F3F8);
  static const lightRaised = Color(0xFFFFFFFF);
  static const lightHover = Color(0xFFEEEDF4);
  static const lightPressed = Color(0xFFE4E3EC);
  static const lightText = Color(0xFF1C1B22);
  static const lightDim = Color(0xFF5C5868);
  static const lightFaint = Color(0xFF6B6678);
  static const lightLine = Color(0xFFE3E2E7);
  static const lightLineStrong = Color(0xFFC8C6D2);
  static const lightSelection = Color(0xFFEBE9FA);
  static const lightOnSelection = Color(0xFF2A2158);
  static const lightSecondary = Color(0xFF6E6880);

  static const successDark = Color(0xFF46D39A);
  static const successLight = Color(0xFF146E52);
  static const successContainerDark = Color(0xFF1A2B2B);
  static const successContainerLight = Color(0xFFE3EEEA);

  static const warningDark = Color(0xFFF5B544);
  static const warningLight = Color(0xFF805A08);
  static const warningContainerDark = Color(0xFF2F2721);
  static const warningContainerLight = Color(0xFFF0EBE1);

  static const dangerDark = Color(0xFFE25C78);
  static const dangerLight = Color(0xFFA3364E);
  static const dangerContainerDark = Color(0xFF291B25);
  static const dangerContainerLight = Color(0xFFF4E7EA);
}
