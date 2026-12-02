import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app.dart';
import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/flat/domain/flat_models.dart';
import '../../features/flat/presentation/flat_providers.dart';
import '../../features/notifications/providers/notifications_providers.dart';
import '../../features/profile/presentation/profile_providers.dart';
import 'all_screens_sheet.dart';
import 'app_avatar.dart';
import 'switch_flat_sheet.dart';

/// Global compact header matching the reference UI across all authenticated screens.
class AppTopBar extends ConsumerWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.flatId,
    this.title,
    this.showBack = false,
    this.flatName,
    this.userName,
    this.currencyCode = 'INR',
    this.onBack,
  });

  final String? flatId;
  final String? title;
  final bool showBack;
  final String? flatName;
  final String? userName;
  final String currencyCode;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateStreamProvider).value;
    final profile = ref.watch(userProfileProvider).value;
    final flatsAsync = ref.watch(myFlatsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final userFullName =
        (profile?.fullName.isNotEmpty == true ? profile!.fullName : null) ??
            user?.fullName;
    final resolvedUserName = userName ??
        (userFullName != null && userFullName.isNotEmpty
            ? userFullName
            : 'User');
    final firstName = resolvedUserName.split(' ').first;

    Flat? activeFlat;
    final flats = flatsAsync.value ?? const <Flat>[];
    if (flatId != null && flats.isNotEmpty) {
      for (final f in flats) {
        if (f.id == flatId) {
          activeFlat = f;
          break;
        }
      }
    }
    activeFlat ??= flats.isNotEmpty ? flats.first : null;
    final resolvedFlatName = flatName ?? activeFlat?.name ?? 'FlatMaates';
    final resolvedFlatId = flatId ?? activeFlat?.id;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(
          bottom: BorderSide(color: AppColors.borderOf(context), width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 55,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (showBack) ...[
                  IconButton(
                    icon: const Icon(Icons.arrow_back, size: 20),
                    tooltip:
                        MaterialLocalizations.of(context).backButtonTooltip,
                    color: AppColors.textPrimaryOf(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    onPressed: onBack ?? () => _handleBack(context, resolvedFlatId),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      title ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.topBarTitle.copyWith(
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: InkWell(
                      onTap: resolvedFlatId == null
                          ? null
                          : () => showSwitchFlatSheet(
                                context,
                                currentFlatId: resolvedFlatId,
                              ),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FlatMonogramAvatar(
                              letter: resolvedFlatName.isNotEmpty
                                  ? resolvedFlatName[0]
                                  : 'F',
                              size: 34,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          resolvedFlatName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.topBarTitle.copyWith(
                                            fontSize: 14,
                                            color: AppColors.textPrimaryOf(context),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 16,
                                        color: AppColors.textMutedOf(context),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '$firstName · $currencyCode',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.topBarSubtitle.copyWith(
                                      color: AppColors.textMutedOf(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                _HeaderIconButton(
                  icon: Icons.grid_view_outlined,
                  tooltip: 'All Screens',
                  onTap: () => showAllScreensSheet(context, flatId: resolvedFlatId),
                ),
                _HeaderIconButton(
                  icon: isDark
                      ? Icons.light_mode_outlined
                      : Icons.nightlight_round_outlined,
                  tooltip: 'Toggle Theme',
                  onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _HeaderIconButton(
                      icon: Icons.notifications_none,
                      tooltip: 'Notifications',
                      onTap: () => context.push(AppRoutes.notifications),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.badgeRed,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            unreadCount > 9 ? '9+' : '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => context.push(
                    resolvedFlatId != null
                        ? '/profile?flatId=$resolvedFlatId'
                        : '/profile',
                  ),
                  child: AppAvatar(
                    name: resolvedUserName,
                    avatarUrl: profile?.avatarUrl,
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleBack(BuildContext context, String? resolvedFlatId) {
    if (context.canPop()) {
      context.pop();
    } else if (resolvedFlatId != null) {
      context.go('/flats/$resolvedFlatId/dashboard');
    } else {
      context.go(AppRoutes.home);
    }
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      color: AppColors.textSecondaryOf(context),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      onPressed: onTap,
    );
  }
}
