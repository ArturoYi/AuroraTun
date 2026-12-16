import 'package:aurora_tun_desktop/core/native/native_window.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar/window_title.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar/windows_caption_button.dart';
import 'package:material_ui/material_ui.dart';

/// Windows 标题栏：系统按钮已隐藏，右侧自绘最小化 / 最大化 / 关闭按钮。
class WindowsTopBar extends StatefulWidget {
  const WindowsTopBar({super.key});

  static const minimizeKey = Key('window-minimize-button');
  static const maximizeKey = Key('window-maximize-button');
  static const closeKey = Key('window-close-button');

  @override
  State<WindowsTopBar> createState() => _WindowsTopBarState();
}

class _WindowsTopBarState extends State<WindowsTopBar> {
  bool _isMaximized = false;
  VoidCallback? _removeMaximizedListener;

  @override
  void initState() {
    super.initState();
    // 窗口在首帧之后才可用
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _removeMaximizedListener = NativeWindow.addMaximizedListener((value) {
        if (mounted && value != _isMaximized) {
          setState(() => _isMaximized = value);
        }
      });
      setState(() => _isMaximized = NativeWindow.isMaximized);
    });
  }

  @override
  void dispose() {
    _removeMaximizedListener?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: WindowTitle(leftInset: 16)),
        const WindowsCaptionButton(
          key: WindowsTopBar.minimizeKey,
          icon: Icons.remove,
          tooltip: '最小化',
          onPressed: NativeWindow.minimize,
        ),
        MaximizeButtonArea(
          child: WindowsCaptionButton(
            key: WindowsTopBar.maximizeKey,
            icon: _isMaximized ? Icons.filter_none : Icons.crop_square_outlined,
            iconSize: _isMaximized ? 14 : 16,
            tooltip: _isMaximized ? '还原' : '最大化',
            onPressed: NativeWindow.toggleMaximize,
          ),
        ),
        const WindowsCaptionButton(
          key: WindowsTopBar.closeKey,
          icon: Icons.close,
          tooltip: '关闭',
          isDestructive: true,
          onPressed: NativeWindow.close,
        ),
      ],
    );
  }
}
