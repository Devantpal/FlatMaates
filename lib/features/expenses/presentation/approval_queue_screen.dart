import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/expense_draft_models.dart';
import 'expense_drafts_providers.dart';
import 'expenses_providers.dart';

/// Reference Page 30: Approval Queue screen with Policy link, Disputed / Partial / Pending
/// draft cards, and Dispute / Reject / Approve actions.
class ApprovalQueueScreen extends ConsumerWidget {
  const ApprovalQueueScreen({
    super.key,
    required this.flatId,
  });

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftsAsync = ref.watch(flatExpenseDraftsProvider(flatId));
    final members =
        ref.watch(flatMembersProvider(flatId)).value ?? const <FlatMember>[];
    final activeCount =
        members.where((m) => m.status == MembershipStatus.active).length;

    return AppScaffold(
      flatId: flatId,
      title: 'Approvals',
      showBack: true,
      currentTab: AppNavTab.shared,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(flatExpenseDraftsProvider(flatId));
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            14,
            AppSpacing.pageHorizontal,
            24,
          ),
          children: [
            Text(
              'Approval Queue',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Policy: majority',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMutedOf(context),
              ),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => context.push('/flats/$flatId/admin'),
              child: const Text(
                'Change Policy →',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 14),
            draftsAsync.when(
              loading: () => const AppLoadingState(itemCount: 3),
              error: (err, _) => AppErrorState(
                message: 'Could not load approval queue.',
                onRetry: () => ref.invalidate(flatExpenseDraftsProvider(flatId)),
              ),
              data: (drafts) {
                final queue = drafts
                    .where((d) =>
                        d.status != ExpenseDraftStatus.approved &&
                        d.status != ExpenseDraftStatus.duplicate)
                    .toList();

                if (queue.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.verified_outlined,
                    title: 'All expenses reviewed',
                    subtitle:
                        'No pending or disputed drafts awaiting approval right now.',
                    actionLabel: '+ Add Expense',
                    onAction: () =>
                        context.push('/flats/$flatId/expenses/new'),
                  );
                }

                return Column(
                  children: queue.map((draft) {
                    final payer = _resolveName(
                      draft.payerMemberId ?? draft.createdBy,
                      members,
                    );
                    final memberDivisor = activeCount > 0 ? activeCount : 1;
                    final sharePaise = draft.amount.paise ~/ memberDivisor;

                    final (statusLabel, statusKind, isDisputed) =
                        switch (draft.status) {
                      ExpenseDraftStatus.rejected => (
                          'Disputed',
                          AppStatusKind.disputed,
                          true,
                        ),
                      ExpenseDraftStatus.edited => (
                          'Partial',
                          AppStatusKind.partial,
                          false,
                        ),
                      _ => ('Pending', AppStatusKind.pending, false),
                    };

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppStatusText(
                                        label: statusLabel,
                                        kind: statusKind,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        draft.description,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Paid by $payer · Quorum 1/$memberDivisor',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textMutedOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      AppFormatters.inr(draft.amount),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimaryOf(context),
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'You: ${AppFormatters.inrPaise(sharePaise)}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textMutedOf(context),
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: AppButton(
                                    label: isDisputed
                                        ? 'Dispute (1)'
                                        : 'Dispute (0)',
                                    variant: AppButtonVariant.secondary,
                                    height: 40,
                                    onPressed: () async {
                                      await ref
                                          .read(expenseDraftsControllerProvider
                                              .notifier)
                                          .rejectDraft(
                                            flatId: flatId,
                                            draftId: draft.id,
                                          );
                                      ref.invalidate(
                                          flatDashboardProvider(flatId));
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: isDisputed
                                      ? AppButton(
                                          label: 'Reject',
                                          variant: AppButtonVariant.destructive,
                                          height: 40,
                                          onPressed: () async {
                                            await ref
                                                .read(
                                                    expenseDraftsControllerProvider
                                                        .notifier)
                                                .rejectDraft(
                                                  flatId: flatId,
                                                  draftId: draft.id,
                                                );
                                            ref.invalidate(
                                                flatDashboardProvider(flatId));
                                          },
                                        )
                                      : AppButton(
                                          label: 'Approve',
                                          variant: AppButtonVariant.success,
                                          height: 40,
                                          onPressed: () async {
                                            final ok = await ref
                                                .read(
                                                    expenseDraftsControllerProvider
                                                        .notifier)
                                                .approveDraft(
                                                  flatId: flatId,
                                                  draftId: draft.id,
                                                );
                                            if (ok) {
                                              await ref
                                                  .read(
                                                      expensesControllerProvider
                                                          .notifier)
                                                  .createFromApprovedDraft(
                                                    flatId: flatId,
                                                    draftId: draft.id,
                                                    payerMemberId:
                                                        draft.payerMemberId,
                                                  );
                                              ref.invalidate(
                                                  flatDashboardProvider(
                                                      flatId));
                                            }
                                          },
                                        ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _resolveName(String id, List<FlatMember> members) {
    for (final m in members) {
      if (m.id == id || m.userId == id) return m.fullName.split(' ').first;
    }
    return 'Flatmate';
  }
}
