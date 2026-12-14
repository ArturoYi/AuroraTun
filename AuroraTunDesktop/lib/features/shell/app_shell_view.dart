import 'package:aurora_tun_desktop/core/router/app_router.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar_area.dart';
import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';

/// 应用主壳：左侧导航保持不动，右侧内容由嵌套路由切换。
@RoutePage(name: 'AppShellViewRoute')
class AppShellView extends StatelessWidget {
  const AppShellView({super.key});

  static const sidebarKey = Key('app-shell-sidebar');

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

class _AppSidebar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerLow,
      child: SizedBox(
        width: 200,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              8,
              16 + WindowTopBarArea.height,
              8,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < _items.length; index++)
                  _SidebarTile(
                    item: _items[index],
                    selected: selectedIndex == index,
                    onTap: () => onSelected(index),
                  ),
              ],
            ),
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
    required this.onTap,
  });

  final _SidebarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.primary : colors.onSurfaceVariant;
    return Padding(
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
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 24,
                    color: foreground,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
