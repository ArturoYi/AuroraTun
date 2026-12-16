import 'package:aurora_tun_desktop/core/native/native_window.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar/macos_top_bar.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar/window_title.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar/windows_top_bar.dart';
import 'package:material_ui/material_ui.dart';

/// 自定义窗口标题栏：替代系统标题栏，按平台分发到具体实现。
///
/// - macOS：[MacosTopBar]，保留系统红绿灯。
/// - Windows / Linux：[WindowsTopBar]，自绘窗口控制按钮。
class WindowTopBarArea extends StatelessWidget {
  const new({super.key});

  /// 标题栏高度，按平台窗口控制按钮所在标题栏高度动态适配。
  ///
  /// - macOS（Big Sur+ 标准 titlebar）：28 pt
  /// - Windows 11：32 px
  /// - Windows 10：28 px
  static double get height => NativeWindow.titleBarHeight;

  static const minimizeKey = WindowsTopBar.minimizeKey;
  static const maximizeKey = WindowsTopBar.maximizeKey;
  static const closeKey = WindowsTopBar.closeKey;

  @override
  Widget build(BuildContext context) {
    final Widget bar;
    if (NativeWindow.usesNativeControlButtons) {
      bar = const MacosTopBar();
    } else if (NativeWindow.usesCustomControlButtons) {
      bar = const WindowsTopBar();
    } else {
      bar = const WindowTitle(leftInset: 16);
    }
    return SizedBox(height: height, width: double.infinity, child: bar);
  }
}
