import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/settlement_models.dart';
import 'settlements_providers.dart';

/// Reference Pages 14 & 26: Settlements screen with Request / Pay via UPI,
/// Open Requests, Verified / Unverified settlements, and Empty state.
class SettlementHistoryScreen extends ConsumerWidget {
  const SettlementHistoryScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settlementsAsync = ref.watch(flatSettlementsProvider(flatId));
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final actionState = ref.watch(settlementsControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    final memberNames = {
      for (final m in members)
        m.id: m.fullName.trim().isNotEmpty ? m.fullName : 'Flatmate',
    };
    final currentMember = members
        .where((m) => m.userId == currentUserId && m.status.isActive)
        .firstOrNull;
    final isAdminOrOwner = currentMember?.role == FlatRole.owner ||
        currentMember?.role == FlatRole.admin;

    return AppScaffold(
      flatId: flatId,
      title: 'Settlements',
      showBack: true,
      currentTab: AppNavTab.shared,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          14,
          AppSpacing.pageHorizontal,
          24,
        ),
        children: [
          Text(
            'Settlements',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Verify incoming payments before updating ledger balances',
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
                  label: 'Request',
                  variant: AppButtonVariant.secondary,
                  height: 42,
                  onPressed: currentMember == null
                      ? null
                      : () => context.push('/flats/$flatId/balances'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Pay via UPI',
                  height: 42,
                  onPressed: currentMember == null
                      ? null
                      : () => context.push('/flats/$flatId/settlements/new'),
                ),
              ),
            ],
          ),
          if (actionState.failure != null) ...[
            const SizedBox(height: 12),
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
          ],
          const SizedBox(height: 14),
          settlementsAsync.when(
            loading: () => const AppLoadingState(itemCount: 3),
            error: (err, _) {
              final msg = err is AppFailure
                  ? err.userMessage
                  : 'Unable to load settlements.';
              return AppErrorState(
                message: msg,
                onRetry: () => ref.invalidate(flatSettlementsProvider(flatId)),
              );
            },
            data: (settlements) {
              if (settlements.isEmpty) {
                return AppEmptyState(
                  title: 'No settlements logged',
                  subtitle:
                      'Pay a flatmate via UPI or Bank Transfer and upload proof.',
                  actionLabel: 'Pay via UPI',
                  onAction: currentMember != null
                      ? () => context.push('/flats/$flatId/settlements/new')
                      : null,
                );
              }

              return Column(
                children: settlements.map((s) {
                  final fromName = memberNames[s.fromMemberId] ?? 'Flatmate';
                  final toName = memberNames[s.toMemberId] ?? 'Flatmate';
                  final isParticipant = currentMember != null &&
                      (s.fromMemberId == currentMember.id ||
                          s.toMemberId == currentMember.id);
                  final isSender = currentMember != null &&
                      s.fromMemberId == currentMember.id;

                  final canComplete = s.status == SettlementStatus.pending &&
                      (isAdminOrOwner || isParticipant);
                  final canCancel = s.status == SettlementStatus.pending &&
                      (isAdminOrOwner ||
                          isSender ||
                          s.createdBy == currentUserId);

                  final (statusLabel, statusKind) = switch (s.status) {
                    SettlementStatus.completed => (
                        'Verified',
                        AppStatusKind.verified,
                      ),
                    SettlementStatus.pending => (
                        'Unverified',
                        AppStatusKind.unverified,
                      ),
                    SettlementStatus.cancelled => (
                        'Rejected',
                        AppStatusKind.rejected,
                      ),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$fromName → $toName',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimaryOf(context),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${s.paymentMethod.dbValue} · shared · ${AppFormatters.isoDate(s.initiatedAt)}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textMutedOf(context),
                                      ),
                                    ),
                                    if (s.reference != null &&
                                        s.reference!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        s.reference!,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textMutedOf(context),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    AppFormatters.inr(s.amount),
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimaryOf(context),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  AppStatusText(
                                    label: statusLabel,
                                    kind: statusKind,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (canComplete || canCancel) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                if (canCancel)
                                  Expanded(
                                    child: AppButton(
                                      label: 'Reject',
                                      icon: Icons.cancel_outlined,
                                      variant: AppButtonVariant.destructive,
                                      height: 38,
                                      onPressed: actionState.isLoading
                                          ? null
                                          : () => ref
                                              .read(
                                                  settlementsControllerProvider
                                                      .notifier)
                                              .cancelSettlement(
                                                flatId: flatId,
                                                settlementId: s.id,
                                              ),
                                    ),
                                  ),
                                if (canCancel && canComplete)
                                  const SizedBox(width: 10),
                                if (canComplete)
                                  Expanded(
                                    child: AppButton(
                                      label: 'Verify',
                                      icon: Icons.check_circle_outline,
                                      variant: AppButtonVariant.success,
                                      height: 38,
                                      onPressed: actionState.isLoading
                                          ? null
                                          : () => ref
                                              .read(
                                                  settlementsControllerProvider
                                                      .notifier)
                                              .completeSettlement(
                                                flatId: flatId,
                                                settlementId: s.id,
                                              ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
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
    );
  }
}
