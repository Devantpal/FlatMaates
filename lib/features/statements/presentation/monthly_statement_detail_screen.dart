import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/canonical_statement_dto.dart';
import '../domain/monthly_statement_models.dart';
import '../domain/statement_delivery.dart';
import 'email_statement_dialog.dart';
import 'monthly_statements_provider.dart';
import 'statement_deliveries_provider.dart';

class MonthlyStatementDetailScreen extends ConsumerWidget {
  const MonthlyStatementDetailScreen({
    required this.flatId,
    required this.billingMonth,
    super.key,
  });

  final String flatId;
  final BillingMonth billingMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(
      monthlyStatementDetailProvider((flatId: flatId, month: billingMonth)),
    );
    final flatName =
        ref.watch(flatDetailProvider(flatId)).value?.name ?? 'FlatMaates Flat';
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final actionState = ref.watch(monthlyStatementsControllerProvider);
    final deliveryState = ref.watch(statementDeliveriesControllerProvider);
    final currentUser = ref.watch(authStateStreamProvider).value ??
        ref.watch(authRepositoryProvider).getCurrentUser();
    final currentUserId = currentUser?.id;
    final currentUserEmail = currentUser?.email;

    final members = membersAsync.value ?? const <FlatMember>[];
    final memberById = {for (final m in members) m.id: m};
    final currentMember = members
        .where((m) => m.userId == currentUserId && m.status.isActive)
        .firstOrNull;
    final canManageStatements =
        currentMember != null && currentMember.role.canManageMembers;

    return Scaffold(
      appBar: AppBar(title: Text('Statement ${billingMonth.value}')),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load statement details.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(
                      monthlyStatementDetailProvider(
                        (flatId: flatId, month: billingMonth),
                      ),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (detail) {
          if (detail == null) {
            return Center(
              child: Text('No statement found for ${billingMonth.value}.'),
            );
          }

          final stmt = detail.statement;
          final canExportFinalized =
              stmt.status.isFinalized && currentMember != null;
          final monthYearLabel =
              StatementFormatters.formatMonthYear(stmt.billingMonth);

          void triggerExport() {
            ref
                .read(monthlyStatementsControllerProvider.notifier)
                .exportAndShareStatement(
                  detail: detail,
                  flatName: flatName,
                  members: members,
                  actorMember: currentMember,
                );
          }

          Future<void> triggerEmail() async {
            final email = currentUserEmail?.trim() ?? '';
            if (email.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No verified account email available.'),
                ),
              );
              return;
            }
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => EmailStatementDialog(
                statementId: stmt.id,
                monthLabel: monthYearLabel,
                recipientEmail: email,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (actionState.failure != null || deliveryState.failure != null) ...[
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      (actionState.failure ?? deliveryState.failure)!
                          .userMessage,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stmt.status.isFinalized
                            ? '$monthYearLabel — Finalized Statement'
                            : '$monthYearLabel — Draft Statement',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Status: ${stmt.status.dbValue}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (canManageStatements && stmt.status.isDraft)
                            FilledButton.icon(
                              onPressed: actionState.isSubmitting
                                  ? null
                                  : () => ref
                                      .read(
                                        monthlyStatementsControllerProvider
                                            .notifier,
                                      )
                                      .finalizeStatement(
                                        flatId: flatId,
                                        billingMonth: billingMonth,
                                        statementId: stmt.id,
                                      ),
                              icon: const Icon(Icons.lock_outline),
                              label: const Text('Finalize'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        stmt.status.isFinalized
                            ? 'Finalized reporting snapshot (immutable historical record).'
                            : 'Draft snapshot — may be refreshed until finalized.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (canExportFinalized) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: actionState.isExporting
                                  ? null
                                  : triggerExport,
                              icon: actionState.isExporting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.picture_as_pdf_outlined),
                              label: Text(
                                actionState.isExporting
                                    ? 'Preparing PDF...'
                                    : 'Export PDF',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: actionState.isExporting
                                  ? null
                                  : triggerExport,
                              icon: const Icon(Icons.share_outlined),
                              label: const Text('Share PDF'),
                            ),
                            OutlinedButton.icon(
                              onPressed: deliveryState.isSendingEmail
                                  ? null
                                  : triggerEmail,
                              icon: deliveryState.isSendingEmail
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.email_outlined),
                              label: Text(
                                deliveryState.isSendingEmail
                                    ? 'Sending...'
                                    : 'Email Statement',
                              ),
                            ),
                          ],
                        ),
                      ],
                      const Divider(height: 24),
                      _SummaryRow(
                        label: 'Total Monthly Expenses',
                        value: stmt.totalExpense.formatInr(),
                      ),
                      _SummaryRow(
                        label: 'Completed Settlements',
                        value: stmt.totalCompletedSettlement.formatInr(),
                      ),
                      _SummaryRow(
                        label: 'Pending Settlements (excluded)',
                        value: stmt.totalPendingSettlement.formatInr(),
                      ),
                      _SummaryRow(
                        label: 'Cancelled Settlements (excluded)',
                        value: stmt.totalCancelledSettlement.formatInr(),
                      ),
                      _SummaryRow(
                        label: 'Closing Net Balance',
                        value: stmt.closingNetBalance.formatInr(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Category Breakdown',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (detail.categories.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No expenses recorded in this month.'),
                  ),
                )
              else
                ...detail.categories.map(
                  (c) => Card(
                    child: ListTile(
                      title: Text(c.category.dbValue),
                      subtitle: Text('${c.expenseCount} expense(s)'),
                      trailing: Text(
                        c.total.formatInr(),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                'Member Summary (Closing as of Month End)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (detail.members.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No active members in statement.'),
                  ),
                )
              else
                ...detail.members.map((m) {
                  final member = memberById[m.memberId];
                  final name = (member?.fullName.trim().isNotEmpty ?? false)
                      ? member!.fullName
                      : 'FlatMaates Member';
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Paid: ${m.totalPaid.formatInr()} • '
                            'Share: ${m.totalShare.formatInr()} • '
                            'Month Net: ${_formatSigned(m.netPositionPaise)}',
                          ),
                          Text(
                            'Settled Paid: ${m.settlementPaid.formatInr()} • '
                            'Received: ${m.settlementReceived.formatInr()}',
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Closing Outstanding: ${_formatClosing(m.closingOutstandingPaise)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              if (stmt.status.isFinalized) ...[
                const SizedBox(height: 16),
                _DeliveryHistorySection(
                  statementId: stmt.id,
                  periodLabel: monthYearLabel,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static String _formatSigned(int paise) {
    if (paise > 0) return '+${Money.fromPaise(paise).formatInr()}';
    if (paise < 0) return '-${Money.fromPaise(-paise).formatInr()}';
    return Money.zero.formatInr();
  }

  static String _formatClosing(int paise) {
    if (paise > 0) return 'Receives ${Money.fromPaise(paise).formatInr()}';
    if (paise < 0) return 'Owes ${Money.fromPaise(-paise).formatInr()}';
    return 'Settled';
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _DeliveryHistorySection extends ConsumerWidget {
  const _DeliveryHistorySection({
    required this.statementId,
    required this.periodLabel,
  });

  final String statementId;
  final String periodLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(statementDeliveriesProvider(statementId));
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Delivery History',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        historyAsync.when(
          loading: () => const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            ),
          ),
          error: (_, _) => Card(
            child: ListTile(
              title: const Text('Unable to load delivery history.'),
              trailing: TextButton(
                onPressed: () =>
                    ref.invalidate(statementDeliveriesProvider(statementId)),
                child: const Text('Retry'),
              ),
            ),
          ),
          data: (deliveries) {
            if (deliveries.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No delivery attempts recorded yet.'),
                ),
              );
            }
            return Column(
              children: deliveries.map((d) {
                final dateLabel =
                    StatementFormatters.formatTimestampUtc(d.attemptedAt);
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: Text('Delivery · ${d.channel.dbValue}'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Statement Period: $periodLabel'),
                            Text('Channel: ${d.channel.dbValue}'),
                            Text('Status: ${d.status.dbValue}'),
                            Text('Attempted: $dateLabel'),
                            Text(
                              'Delivered: ${d.deliveredAt == null ? 'Not delivered' : StatementFormatters.formatTimestampUtc(d.deliveredAt!)}',
                            ),
                            Text('Recipient: ${d.displayRecipient}'),
                            if (d.failureMessage != null)
                              Text('Failure Reason: ${d.failureMessage}'),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                d.channel.isEmail
                                    ? Icons.email_outlined
                                    : Icons.share_outlined,
                                size: 20,
                                color: d.status.isFailed
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${d.channel.dbValue} · $periodLabel',
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              _DeliveryStatusBadge(status: d.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dateLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (d.channel.isEmail && d.recipient != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Recipient: ${d.recipient}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (d.status.isFailed) ...[
                            const SizedBox(height: 6),
                            Text(
                              d.failureMessage != null
                                  ? 'Reason: ${d.failureMessage}'
                                  : 'Delivery attempt failed.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'You can retry sending a new attempt.',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}

class _DeliveryStatusBadge extends StatelessWidget {
  const _DeliveryStatusBadge({required this.status});

  final StatementDeliveryStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      StatementDeliveryStatus.sent ||
      StatementDeliveryStatus.shared =>
        (scheme.primaryContainer, scheme.onPrimaryContainer),
      StatementDeliveryStatus.failed =>
        (scheme.errorContainer, scheme.onErrorContainer),
      StatementDeliveryStatus.prepared =>
        (scheme.secondaryContainer, scheme.onSecondaryContainer),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.dbValue,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
