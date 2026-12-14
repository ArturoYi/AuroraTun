import 'package:aurora_tun_desktop/core/native/native_window.dart';
import 'package:material_ui/material_ui.dart';

/// 自定义窗口标题栏：替代系统标题栏，负责拖动窗口与窗口控制按钮。
///
/// macOS 保留系统红绿灯，左侧留出空间；Windows 隐藏系统按钮，右侧自绘控制按钮。
/// [DragToMoveArea] 本身不绘制背景，标题栏保持透明，底下的页面内容可以透出来。
class WindowTopBarArea extends StatefulWidget {
  const new({super.key});

  /// 标题栏高度，按平台窗口控制按钮所在标题栏高度动态适配。
  ///
  /// - macOS（Big Sur+ 标准 titlebar）：28 pt
  /// - Windows 11：32 px
  /// - Windows 10：28 px
  static double get height => NativeWindow.titleBarHeight;

  /// macOS 红绿灯按钮占用的左侧宽度。
  static const macTrafficLightInset = 80.0;

  static const minimizeKey = Key('window-minimize-button');
  static const maximizeKey = Key('window-maximize-button');
  static const closeKey = Key('window-close-button');

  @override
  State<WindowTopBarArea> createState() => _WindowTopBarAreaState();
}

class _WindowTopBarAreaState extends State<WindowTopBarArea> {
  bool _isMaximized = false;
  VoidCallback? _removeMaximizedListener;

  @override
  void initState() {
    super.initState();
    if (!NativeWindow.usesCustomControlButtons) {
      return;
    }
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
    final colors = Theme.of(context).colorScheme;
    final showCustomButtons = NativeWindow.usesCustomControlButtons;
    return SizedBox(
      height: WindowTopBarArea.height,
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: DragToMoveArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: NativeWindow.usesNativeControlButtons
                      ? WindowTopBarArea.macTrafficLightInset
                      : 16,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'AuroraTun',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (showCustomButtons) ...[
            _WindowButton(
              key: WindowTopBarArea.minimizeKey,
              icon: Icons.remove,
              tooltip: '最小化',
              onPressed: NativeWindow.minimize,
            ),
            MaximizeButtonArea(
              child: _WindowButton(
                key: WindowTopBarArea.maximizeKey,
                icon: _isMaximized
                    ? Icons.filter_none
                    : Icons.crop_square_outlined,
                iconSize: _isMaximized ? 14 : 16,
                tooltip: _isMaximized ? '还原' : '最大化',
                onPressed: NativeWindow.toggleMaximize,
              ),
            ),
            _WindowButton(
              key: WindowTopBarArea.closeKey,
              icon: Icons.close,
              tooltip: '关闭',
              isDestructive: true,
              onPressed: NativeWindow.close,
            ),
          ],
        ],
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  const _WindowButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconSize = 16,
    this.isDestructive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double iconSize;
  final bool isDestructive;

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final Color background;
    if (!_hovered && !_pressed) {
      background = Colors.transparent;
    } else if (widget.isDestructive) {
      background = _pressed
          ? const Color(0xFFB4271B)
          : const Color(0xFFC42B1C);
    } else {
      background = colors.onSurface.withValues(alpha: _pressed ? 0.12 : 0.08);
    }
    final foreground = (_hovered || _pressed) && widget.isDestructive
        ? Colors.white
        : colors.onSurfaceVariant;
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
              color: background,
              child: SizedBox(
                width: 46,
                height: WindowTopBarArea.height,
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
