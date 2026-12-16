import 'package:aurora_tun_desktop/core/native/native_window.dart';
import 'package:aurora_tun_desktop/core/settings/sidebar_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 标题栏左侧区域：侧边栏开关，其余空白可拖动窗口。
///
/// [DragToMoveArea] 本身不绘制背景，标题栏保持透明，底下的页面内容可以透出来。
class WindowTitle extends ConsumerWidget {
  const WindowTitle({super.key, required this.leftInset});

  /// 侧边栏开关的测试定位键。
  static const sidebarToggleKey = Key('app-shell-sidebar-toggle');

  /// 开关左侧留白。
  final double leftInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(sidebarCollapsedProvider);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: leftInset),
        _SidebarToggleButton(
          collapsed: collapsed,
          onPressed: () => ref.read(sidebarCollapsedProvider.notifier).toggle(),
        ),
        Expanded(child: DragToMoveArea(child: SizedBox.expand())),
      ],
    );
  }
}

class _SidebarToggleButton extends StatelessWidget {
  const _SidebarToggleButton({
    required this.collapsed,
    required this.onPressed,
  });

  final bool collapsed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tooltip = collapsed ? '展开侧边栏' : '收起侧边栏';
    return IconButton(
      key: WindowTitle.sidebarToggleKey,
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 16,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        minimumSize: Size(28, NativeWindow.titleBarHeight),
        maximumSize: Size(28, NativeWindow.titleBarHeight),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: colors.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      icon: Icon(collapsed ? Icons.menu : Icons.menu_open),
    );
  }
}
