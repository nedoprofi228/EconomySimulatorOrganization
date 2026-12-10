import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/money_format.dart';
import '../router.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Элемент навигации боковой панели ПК-версии.
class _SidebarItem {
  final Key key;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final bool Function(String path) isActive;

  const _SidebarItem({
    required this.key,
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
    required this.isActive,
  });
}

/// Левая боковая панель навигации для десктопного каркаса (`220px` / `68px`).
class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    required this.currentPath,
    this.compact = false,
    this.isIdle = false,
    super.key,
  });

  final String currentPath;
  final bool compact;
  final bool isIdle;

  static final List<_SidebarItem> _mainItems = [
    _SidebarItem(
      key: const Key('sidebar_item_dashboard'),
      label: 'Пульт предприятия',
      icon: Icons.speed_outlined,
      activeIcon: Icons.speed,
      route: AppRoutePaths.simulator,
      isActive: (path) =>
          path == AppRoutePaths.simulator ||
          path == AppRoutePaths.home ||
          path == AppRoutePaths.crisisDashboard ||
          path == AppRoutePaths.paymentCalendar,
    ),
    _SidebarItem(
      key: const Key('sidebar_item_management'),
      label: 'Управление',
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune,
      route: AppRoutePaths.management,
      isActive: (path) => path.startsWith(AppRoutePaths.management),
    ),
    _SidebarItem(
      key: const Key('sidebar_item_analytics'),
      label: 'Отчёты и аналитика',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart,
      route: AppRoutePaths.analytics,
      isActive: (path) => path.startsWith(AppRoutePaths.analytics),
    ),
    _SidebarItem(
      key: const Key('sidebar_item_book'),
      label: 'Экономическая книга',
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book,
      route: AppRoutePaths.book,
      isActive: (path) => path.startsWith(AppRoutePaths.book),
    ),
    _SidebarItem(
      key: const Key('sidebar_item_cases'),
      label: 'Учебные кейсы',
      icon: Icons.school_outlined,
      activeIcon: Icons.school,
      route: AppRoutePaths.cases,
      isActive: (path) =>
          path.startsWith(AppRoutePaths.cases) ||
          path == AppRoutePaths.chooseBusiness ||
          path == AppRoutePaths.gameSetup ||
          path == AppRoutePaths.firstLaunch,
    ),
  ];

  static final List<_SidebarItem> _bottomItems = [
    _SidebarItem(
      key: const Key('sidebar_item_saves'),
      label: 'Сохранения',
      icon: Icons.save_outlined,
      activeIcon: Icons.save,
      route: AppRoutePaths.saves,
      isActive: (path) => path == AppRoutePaths.saves,
    ),
    _SidebarItem(
      key: const Key('sidebar_item_settings'),
      label: 'Настройки',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      route: AppRoutePaths.settings,
      isActive: (path) =>
          path == AppRoutePaths.settings ||
          path == AppRoutePaths.about ||
          path == AppRoutePaths.more,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final width = compact ? 68.0 : 220.0;
    return Material(
      key: const Key('desktop_sidebar'),
      color: AppColors.surface,
      child: Container(
        width: width,
        decoration: const BoxDecoration(
          border: Border(
            right: BorderSide(color: AppColors.cardBorder, width: 1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(compact: compact),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.md,
                ),
                children: [
                  for (final item in _mainItems) ...[
                    _SidebarTile(
                      item: item,
                      compact: compact,
                      selected: isIdle && currentPath == AppRoutePaths.home
                          ? item.route == AppRoutePaths.cases
                          : item.isActive(currentPath),
                      onTap: () => context.go(item.route),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in _bottomItems) ...[
                    _SidebarTile(
                      item: item,
                      compact: compact,
                      selected: item.isActive(currentPath),
                      onTap: () => context.go(item.route),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  if (!compact) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Text(
                        'РБ · $defaultCurrencySymbol · Настольная версия',
                        style: AppTextStyles.labelSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader({required bool compact}) {
    const brandIcon = CircleAvatar(
      radius: 17,
      backgroundColor: AppColors.primaryLight,
      child: Icon(Icons.trending_up, size: 19, color: AppColors.primaryDark),
    );

    if (compact) {
      return const SizedBox(
        height: 60,
        child: Center(
          child: Tooltip(
            message: 'Экономическая лаборатория',
            child: brandIcon,
          ),
        ),
      );
    }

    return const SizedBox(
      height: 60,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          children: [
            brandIcon,
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'Экономическая\nлаборатория',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarTile extends StatefulWidget {
  const _SidebarTile({
    required this.item,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  final _SidebarItem item;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.selected
        ? AppColors.primaryLight
        : (_hovered ? AppColors.surfaceSubtle : Colors.transparent);
    final fgColor = widget.selected
        ? AppColors.primaryDark
        : AppColors.textPrimary;

    final content = Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 0 : AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.borderRadiusMd,
      ),
      child: widget.compact
          ? Center(
              child: Icon(
                widget.selected ? widget.item.activeIcon : widget.item.icon,
                size: 20,
                color: fgColor,
              ),
            )
          : Row(
              children: [
                Icon(
                  widget.selected ? widget.item.activeIcon : widget.item.icon,
                  size: 19,
                  color: fgColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontSize: 13.5,
                      height: 1.2,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: fgColor,
                    ),
                  ),
                ),
              ],
            ),
    );

    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        key: widget.item.key,
        onTap: widget.onTap,
        borderRadius: AppSpacing.borderRadiusMd,
        child: content,
      ),
    );

    if (widget.compact) {
      return Tooltip(message: widget.item.label, child: tile);
    }
    return tile;
  }
}
