import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import 'quick_action_sheet.dart';

enum AppNavTab {
  home,
  shared,
  personal,
  hub,
}

/// Global 5-slot bottom navigation bar matching the reference UI:
/// `Home   Shared   [+]   Personal   Hub`
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentTab,
    required this.flatId,
    this.pendingSharedCount = 0,
  });

  final AppNavTab? currentTab;
  final String flatId;
  final int pendingSharedCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(
          top: BorderSide(color: AppColors.borderOf(context), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
                selected: currentTab == AppNavTab.home,
                onTap: () => context.go('/flats/$flatId/dashboard'),
              ),
              _NavItem(
                icon: Icons.account_balance_wallet_outlined,
                activeIcon: Icons.account_balance_wallet,
                label: 'Shared',
                selected: currentTab == AppNavTab.shared,
                badgeCount: pendingSharedCount,
                onTap: () => context.go('/flats/$flatId/shared-ledger'),
              ),
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: () => showQuickActionSheet(context, flatId: flatId),
                    child: Container(
                      width: 48,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: AppShadows.fab,
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.handshake_outlined,
                activeIcon: Icons.handshake,
                label: 'Personal',
                selected: currentTab == AppNavTab.personal,
                onTap: () => context.go('/flats/$flatId/personal-ledger'),
              ),
              _NavItem(
                icon: Icons.grid_view_outlined,
                activeIcon: Icons.grid_view_rounded,
                label: 'Hub',
                selected: currentTab == AppNavTab.hub,
                onTap: () => context.go('/flats/$flatId/hub'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? (AppColors.isDark(context) ? Colors.white : AppColors.primary)
        : AppColors.textMutedOf(context);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  selected ? activeIcon : icon,
                  size: 21,
                  color: color,
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -10,
                    top: -4,
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
