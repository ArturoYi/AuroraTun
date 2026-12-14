import 'package:aurora_tun_desktop/core/router/app_router.dart';
import 'package:aurora_tun_desktop/core/settings/sidebar_provider.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar_area.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 应用主壳：左侧导航保持不动，右侧内容由嵌套路由切换。
@RoutePage(name: 'AppShellViewRoute')
class AppShellView extends StatelessWidget {
  const AppShellView({super.key});

  static const sidebarKey = Key('app-shell-sidebar');
  static const sidebarToggleKey = Key('app-shell-sidebar-toggle');

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter(
      routes: const [HomeViewRoute(), SettingsViewRoute()],
      builder: (context, child) {
        final tabsRouter = AutoTabsRouter.of(context);
        return Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              Row(
                children: [
                  _AppSidebar(
                    key: sidebarKey,
                    selectedIndex: tabsRouter.activeIndex,
                    onSelected: tabsRouter.setActiveIndex,
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  Expanded(child: child),
                ],
              ),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: WindowTopBarArea(),
              ),
            ],
          ),
        );
      },
    );
  }
}

const _expandedSidebarWidth = 200.0;
const _collapsedSidebarWidth = 72.0;
const _sidebarAnimationDuration = Duration(milliseconds: 200);

class _AppSidebar extends ConsumerWidget {
  const _AppSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = <_SidebarItem>[
    _SidebarItem(
      label: '首页',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
    ),
    _SidebarItem(
      label: '设置',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final collapsed = ref.watch(sidebarCollapsedProvider);
    return AnimatedContainer(
      duration: _sidebarAnimationDuration,
      curve: Curves.easeInOut,
      width: collapsed ? _collapsedSidebarWidth : _expandedSidebarWidth,
      decoration: BoxDecoration(color: colors.surfaceContainerLow),
      clipBehavior: Clip.hardEdge,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, 16 + WindowTopBarArea.height, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.end,
                children: [
                  IconButton(
                    key: AppShellView.sidebarToggleKey,
                    tooltip: collapsed ? '展开侧边栏' : '收起侧边栏',
                    color: colors.onSurfaceVariant,
                    icon: Icon(
                      collapsed ? Icons.chevron_right : Icons.chevron_left,
                      size: 20,
                    ),
                    onPressed: () =>
                        ref.read(sidebarCollapsedProvider.notifier).toggle(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < _items.length; index++)
                _SidebarTile(
                  item: _items[index],
                  selected: selectedIndex == index,
                  collapsed: collapsed,
                  onTap: () => onSelected(index),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final _SidebarItem item;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.primary : colors.onSurfaceVariant;
    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 16 : 8),
              child: Row(
                children: [
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 24,
                    color: foreground,
                  ),
                  AnimatedContainer(
                    duration: _sidebarAnimationDuration,
                    width: collapsed ? 0 : 8,
                  ),
                  Expanded(
                    child: AnimatedOpacity(
                      opacity: collapsed ? 0 : 1,
                      duration: _sidebarAnimationDuration,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: foreground,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return collapsed ? Tooltip(message: item.label, child: tile) : tile;
  }
}
