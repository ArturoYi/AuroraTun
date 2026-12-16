import 'package:aurora_tun_desktop/core/native/native_window.dart';
import 'package:material_ui/material_ui.dart';

/// Windows 风格的标题栏窗口控制按钮。
class WindowsCaptionButton extends StatefulWidget {
  const WindowsCaptionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconSize = 16,
    this.isDestructive = false,
  });

  static const double width = 46;

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double iconSize;

  /// 关闭按钮使用红色悬停态。
  final bool isDestructive;

  @override
  State<WindowsCaptionButton> createState() => _WindowsCaptionButtonState();
}

class _WindowsCaptionButtonState extends State<WindowsCaptionButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _active => _hovered || _pressed;

  Color _background(ColorScheme colors) {
    if (!_active) return Colors.transparent;
    if (widget.isDestructive) {
      return _pressed ? const Color(0xFFB4271B) : const Color(0xFFC42B1C);
    }
    return colors.onSurface.withValues(alpha: _pressed ? 0.12 : 0.08);
  }

  Color _foreground(ColorScheme colors) =>
      _active && widget.isDestructive ? Colors.white : colors.onSurfaceVariant;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        waitDuration: const Duration(milliseconds: 600),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() {
            _hovered = false;
            _pressed = false;
          }),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: widget.onPressed,
            child: ColoredBox(
              color: _background(colors),
              child: SizedBox(
                width: WindowsCaptionButton.width,
                height: NativeWindow.titleBarHeight,
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: _foreground(colors),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
