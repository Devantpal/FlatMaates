import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../settlements/domain/member_outstanding_balance_models.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import 'members_providers.dart';

/// Reference Page 12: Members / Flatmates & Occupancy screen.
class FlatMembersScreen extends ConsumerWidget {
  const FlatMembersScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final actionState = ref.watch(membersControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;
    final flat = ref.watch(flatDetailProvider(flatId)).value;
    final balances = ref.watch(outstandingBalancesForFlatProvider(flatId)).value ??
        const <MemberOutstandingBalance>[];
    final balanceMap = {
      for (final b in balances) b.memberId: b.outstandingBalancePaise,
    };

    return AppScaffold(
      flatId: flatId,
      title: 'Members',
      showBack: true,
      currentTab: AppNavTab.hub,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          14,
          AppSpacing.pageHorizontal,
          24,
        ),
        children: [
          if (actionState.failure != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorSurface,
                borderRadius: AppRadius.input,
                border: Border.all(color: AppColors.errorBorder),
              ),
              child: Text(
                actionState.failure!.userMessage,
                style: const TextStyle(fontSize: 12.5, color: AppColors.error),
              ),
            ),
            const SizedBox(height: 12),
          ],
          membersAsync.when(
            loading: () => const AppLoadingState(itemCount: 4),
            error: (err, _) => AppErrorState(
              message: err is AppFailure
                  ? err.userMessage
                  : 'Unable to load members.',
              onRetry: () => ref.invalidate(flatMembersProvider(flatId)),
            ),
            data: (members) {
              final activeCount =
                  members.where((m) => m.status.isActive).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Flatmates & Occupancy',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${flat?.name ?? 'Flat'} · $activeCount member(s)',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMutedOf(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Absence',
                          variant: AppButtonVariant.secondary,
                          height: 40,
                          onPressed: () =>
                              context.push('/flats/$flatId/presence'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: 'Invite QR',
                          variant: AppButtonVariant.secondary,
                          height: 40,
                          onPressed: () =>
                              context.push('/flats/$flatId/invite'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: '+ Add',
                          icon: Icons.person_add_outlined,
                          height: 40,
                          onPressed: () =>
                              context.push('/flats/$flatId/invite'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Column(
                      children: members.indexed.map((entry) {
                        final idx = entry.$1;
                        final member = entry.$2;
                        final isSelf = member.userId == currentUserId;
                        final balPaise = balanceMap[member.id] ?? 0;
                        final balColor = balPaise > 0
                            ? AppColors.success
                            : balPaise < 0
                                ? AppColors.error
                                : AppColors.textMutedOf(context);

                        return Column(
                          children: [
                            if (idx > 0) const Divider(height: 1),
                            InkWell(
                              onTap: () => context.push(
                                '/flats/$flatId/members/${member.id}',
                              ),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  children: [
                                    AppAvatar(
                                      name: member.fullName,
                                      avatarUrl: member.avatarUrl,
                                      size: 40,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${member.fullName}${isSelf ? ' (You)' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimaryOf(
                                                  context),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${member.role.dbValue} · Joined ${AppFormatters.isoDate(member.joinedAt)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMutedOf(
                                                  context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          AppFormatters.inrPaise(
                                            balPaise,
                                            showPlus: true,
                                          ),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: balColor,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        AppStatusText(
                                          label: member.status.isActive
                                              ? 'Active'
                                              : 'Away',
                                          kind: member.status.isActive
                                              ? AppStatusKind.active
                                              : AppStatusKind.away,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 16,
                                      color: AppColors.textHint,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
