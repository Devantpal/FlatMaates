import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/presentation/flat_providers.dart';

/// Reference Page 13: Security & Privacy screen.
class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key, this.flatId});

  final String? flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateStreamProvider).value;
    final flat =
        flatId != null ? ref.watch(flatDetailProvider(flatId!)).value : null;

    return AppScaffold(
      flatId: flatId,
      title: 'Security',
      showBack: true,
      showBottomNav: flatId != null,
      currentTab: AppNavTab.hub,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          14,
          AppSpacing.pageHorizontal,
          24,
        ),
        children: [
          const _SecurityInfoCard(
            title: 'Flat-Level Data Isolation (RLS)',
            description:
                'Row-level security restricts ledger queries strictly to active or historical flat members.',
          ),
          const SizedBox(height: 12),
          const _SecurityInfoCard(
            title: 'Immutable Audit Trail',
            description:
                'Approved entries cannot be silently altered; every change logs actor and timestamp.',
          ),
          const SizedBox(height: 12),
          const _SecurityInfoCard(
            title: 'Zero Credential Storage',
            description:
                'Never stores UPI PINs, banking passwords, or SMS OTPs.',
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Signed in: ${user?.fullName ?? 'Member'}${flat != null ? ' · ${flat.name}' : ''}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Sign Out',
                        variant: AppButtonVariant.secondary,
                        height: 40,
                        onPressed: () async {
                          await ref
                              .read(authControllerProvider.notifier)
                              .signOut();
                          if (context.mounted) {
                            context.go(AppRoutes.login);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Settings',
                        variant: AppButtonVariant.destructive,
                        height: 40,
                        onPressed: () => context.push(
                          '/settings${flatId != null ? '?flatId=$flatId' : ''}',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityInfoCard extends StatelessWidget {
  const _SecurityInfoCard({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lock_outline,
                size: 17,
                color: AppColors.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryOf(context),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
