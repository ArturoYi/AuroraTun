import 'package:aurora_tun_desktop/features/shell/top_bar/window_title.dart';
import 'package:material_ui/material_ui.dart';

/// macOS 标题栏：系统红绿灯由原生绘制，左侧为其留出空间。
class MacosTopBar extends StatelessWidget {
  const MacosTopBar({super.key});

  /// 红绿灯按钮占用的左侧宽度。
  static const trafficLightInset = 80.0;

  @override
  Widget build(BuildContext context) {
    return const WindowTitle(leftInset: trafficLightInset);
  }
}
