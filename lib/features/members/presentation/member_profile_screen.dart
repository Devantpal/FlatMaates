import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../personal_ledger/domain/personal_balance.dart';
import '../../personal_ledger/providers/personal_transactions_providers.dart';
import '../../settlements/domain/member_outstanding_balance_models.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import 'members_providers.dart';

/// Reference Page 24: Member Profile screen.
class MemberProfileScreen extends ConsumerWidget {
  const MemberProfileScreen({
    super.key,
    required this.flatId,
    required this.memberId,
  });

  final String flatId;
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final balances = ref.watch(outstandingBalancesForFlatProvider(flatId)).value ??
        const <MemberOutstandingBalance>[];
    final personalBalances =
        ref.watch(personalBalancesProvider(flatId)).value ??
            const <PersonalBalance>[];

    return AppScaffold(
      flatId: flatId,
      title: 'Member Profile',
      showBack: true,
      currentTab: AppNavTab.hub,
      body: membersAsync.when(
        loading: () => const AppLoadingState(itemCount: 2),
        error: (_, _) => AppErrorState(
          message: 'Unable to load member profile.',
          onRetry: () => ref.invalidate(flatMembersProvider(flatId)),
        ),
        data: (members) {
          final member =
              members.where((m) => m.id == memberId).firstOrNull;
          if (member == null) {
            return const AppEmptyState(
              title: 'Member not found',
              subtitle: 'This flatmate record is no longer available.',
            );
          }

          final sharedBal = balances
                  .where((b) => b.memberId == memberId)
                  .firstOrNull
                  ?.outstandingBalancePaise ??
              0;
          final personalBal = -(personalBalances
                  .where((b) => b.memberId == memberId)
                  .firstOrNull
                  ?.balancePaise ??
              0);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              14,
              AppSpacing.pageHorizontal,
              24,
            ),
            children: [
              AppCard(
                child: Row(
                  children: [
                    AppAvatar(
                      name: member.fullName,
                      avatarUrl: member.avatarUrl,
                      size: 52,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  member.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              AppStatusText(
                                label:
                                    member.status.isActive ? 'Active' : 'Away',
                                kind: member.status.isActive
                                    ? AppStatusKind.active
                                    : AppStatusKind.away,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${member.role.dbValue} · Joined ${AppFormatters.isoDate(member.joinedAt)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                          if (member.upiId != null &&
                              member.upiId!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              member.upiId!,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Shared Balance',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppFormatters.inrPaise(sharedBal, showPlus: true),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: sharedBal >= 0
                                  ? AppColors.success
                                  : AppColors.error,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Personal With You',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppFormatters.inrPaise(personalBal, showPlus: true),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: personalBal > 0
                                  ? AppColors.success
                                  : personalBal < 0
                                      ? AppColors.error
                                      : AppColors.textPrimaryOf(context),
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Absence / Exit',
                      variant: AppButtonVariant.secondary,
                      onPressed: () =>
                          context.push('/flats/$flatId/presence'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Member Statement',
                      onPressed: () =>
                          context.push('/flats/$flatId/statements'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
