import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../statements/domain/canonical_statement_dto.dart';
import '../domain/personal_balance.dart';
import '../domain/personal_outstanding.dart';
import '../domain/personal_repayment.dart';
import '../domain/personal_transaction.dart';
import '../providers/personal_repayments_providers.dart';
import '../providers/personal_transactions_providers.dart';
import 'create_personal_repayment_screen.dart';

class PersonalLedgerScreen extends ConsumerWidget {
  const PersonalLedgerScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balancesAsync = ref.watch(personalBalancesProvider(flatId));
    final transactionsAsync =
        ref.watch(flatPersonalTransactionsProvider(flatId));
    final outstandingAsync =
        ref.watch(personalOutstandingBalancesProvider(flatId));
    final repaymentsAsync = ref.watch(personalRepaymentsProvider(flatId));
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final flatName =
        ref.watch(flatDetailProvider(flatId)).value?.name ?? 'FlatMaates Flat';
    final actionState = ref.watch(personalTransactionsControllerProvider);
    final repaymentActionState = ref.watch(personalRepaymentsControllerProvider);
    final currentUser = ref.watch(authStateStreamProvider).value ??
        ref.watch(authRepositoryProvider).getCurrentUser();
    final currentUserId = currentUser?.id;

    final members = membersAsync.value ?? const <FlatMember>[];
    final activeMembers =
        members.where((m) => m.status.isActive).toList(growable: false);
    final memberById = {for (final m in members) m.id: m};
    final currentMember = activeMembers
        .where((m) => m.userId == currentUserId)
        .firstOrNull;
    final canRecord = currentMember != null && activeMembers.length > 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Personal Ledger')),
      floatingActionButton: canRecord
          ? FloatingActionButton.extended(
              onPressed: () =>
                  context.push('/flats/$flatId/personal-ledger/new'),
              icon: const Icon(Icons.add),
              label: const Text('Record Transaction'),
            )
          : null,
      body: balancesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load personal ledger.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      ref.invalidate(personalBalancesProvider(flatId));
                      ref.invalidate(flatPersonalTransactionsProvider(flatId));
                      ref.invalidate(
                        personalOutstandingBalancesProvider(flatId),
                      );
                      ref.invalidate(personalRepaymentsProvider(flatId));
                      ref.invalidate(flatMembersProvider(flatId));
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (balances) {
          final myBalance = currentMember == null
              ? null
              : balances
                  .where((b) => b.memberId == currentMember.id)
                  .firstOrNull;
          final roommates = currentMember == null
              ? balances
              : balances
                  .where((b) => b.memberId != currentMember.id)
                  .toList(growable: false);

          final myTxAsync = currentMember != null
              ? ref.watch(
                  myPersonalTransactionsProvider(
                    (flatId: flatId, memberId: currentMember.id),
                  ),
                )
              : transactionsAsync;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(personalBalancesProvider(flatId));
              ref.invalidate(flatPersonalTransactionsProvider(flatId));
              ref.invalidate(personalOutstandingBalancesProvider(flatId));
              ref.invalidate(personalRepaymentsProvider(flatId));
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                Text(
                  'Flat: $flatName • Private personal money (separate from shared expenses)',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                if (actionState.failure != null ||
                    repaymentActionState.failure != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        (repaymentActionState.failure ?? actionState.failure)!
                            .userMessage,
                        style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _MyPersonalPositionCard(balance: myBalance),
                const SizedBox(height: 20),
                Text(
                  'Roommate Balances',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (roommates.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No other active flatmates.'),
                    ),
                  )
                else
                  ...roommates.map((b) {
                    final name = _memberName(memberById, b.memberId);
                    final label = _roommatePerspectiveLabel(name, b.balancePaise);
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(name[0].toUpperCase()),
                        ),
                        title: Text(name),
                        subtitle: Text(label),
                        trailing: Text(
                          b.balancePaise == 0
                              ? '₹0.00'
                              : Money.fromPaise(b.balancePaise.abs())
                                  .formatInr(),
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 20),
                Text(
                  'Recent Transactions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                myTxAsync.when(
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator(),
                    ),
                  ),
                  error: (err, _) => Card(
                    child: ListTile(
                      title: Text(
                        err is AppFailure
                            ? err.userMessage
                            : 'Unable to load personal transactions.',
                      ),
                      trailing: TextButton(
                        onPressed: () => ref.invalidate(
                          flatPersonalTransactionsProvider(flatId),
                        ),
                        child: const Text('Retry'),
                      ),
                    ),
                  ),
                  data: (txs) {
                    if (txs.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              const Text(
                                'No personal transactions yet.',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Record money exchanged with a flatmate to start your personal ledger.',
                                textAlign: TextAlign.center,
                              ),
                              if (canRecord) ...[
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: () => context.push(
                                    '/flats/$flatId/personal-ledger/new',
                                  ),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Record Transaction'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: txs.map((tx) {
                        final fromName =
                            _memberName(memberById, tx.fromMemberId);
                        final toName = _memberName(memberById, tx.toMemberId);
                        final title = _transactionDirectionTitle(
                          tx: tx,
                          currentMemberId: currentMember?.id,
                          fromName: fromName,
                          toName: toName,
                        );
                        final canCancel = tx.status.isRecorded &&
                            currentMember != null &&
                            (currentMember.role.canManageMembers ||
                                tx.createdBy == currentUserId);

                        return Card(
                          child: ListTile(
                            leading: Icon(
                              tx.status.isCancelled
                                  ? Icons.cancel_outlined
                                  : tx.fromMemberId == currentMember?.id
                                      ? Icons.arrow_upward
                                      : Icons.arrow_downward,
                            ),
                            title: Text(title),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  StatementFormatters.formatTimestampUtc(
                                    tx.occurredAt,
                                  ),
                                ),
                                if (tx.description != null &&
                                    tx.description!.trim().isNotEmpty)
                                  Text(tx.description!),
                                if (tx.status.isCancelled)
                                  Text(
                                    'Cancelled',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  tx.amount.formatInr(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        decoration: tx.status.isCancelled
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                ),
                                if (canCancel)
                                  IconButton(
                                    tooltip: 'Cancel Transaction',
                                    icon: const Icon(Icons.close),
                                    onPressed: actionState.isSubmitting
                                        ? null
                                        : () => _confirmCancel(
                                              context,
                                              ref,
                                              tx,
                                            ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Outstanding Obligations',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                outstandingAsync.when(
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator(),
                    ),
                  ),
                  error: (err, _) => Card(
                    child: ListTile(
                      title: Text(
                        err is AppFailure
                            ? err.userMessage
                            : 'Unable to load outstanding obligations.',
                      ),
                      trailing: TextButton(
                        onPressed: () => ref.invalidate(
                          personalOutstandingBalancesProvider(flatId),
                        ),
                        child: const Text('Retry'),
                      ),
                    ),
                  ),
                  data: (outstandingList) {
                    if (outstandingList.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Text(
                                "You're all settled up.",
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 4),
                              Text('No outstanding personal repayments.'),
                            ],
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: outstandingList.map((o) {
                        final debtorName =
                            _memberName(memberById, o.debtorMemberId);
                        final creditorName =
                            _memberName(memberById, o.creditorMemberId);
                        final headline = _outstandingPerspectiveLabel(
                          outstanding: o,
                          currentMemberId: currentMember?.id,
                          debtorName: debtorName,
                          creditorName: creditorName,
                        );
                        final canRepay = currentMember != null &&
                            (currentMember.role.canManageMembers ||
                                o.debtorMemberId == currentMember.id ||
                                o.creditorMemberId == currentMember.id);
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    headline,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (canRepay) ...[
                                  const SizedBox(width: 12),
                                  FilledButton.tonal(
                                    onPressed: () => _openCreateRepayment(
                                      context,
                                      o,
                                    ),
                                    child: const Text('Record Repayment'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Recent Repayments',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                repaymentsAsync.when(
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator(),
                    ),
                  ),
                  error: (err, _) => Card(
                    child: ListTile(
                      title: Text(
                        err is AppFailure
                            ? err.userMessage
                            : 'Unable to load repayments.',
                      ),
                      trailing: TextButton(
                        onPressed: () => ref.invalidate(
                          personalRepaymentsProvider(flatId),
                        ),
                        child: const Text('Retry'),
                      ),
                    ),
                  ),
                  data: (repayments) {
                    if (repayments.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: Text('No repayments yet.')),
                        ),
                      );
                    }
                    return Column(
                      children: repayments.map((rep) {
                        final fromName =
                            _memberName(memberById, rep.fromMemberId);
                        final toName = _memberName(memberById, rep.toMemberId);
                        final canCancel = rep.status.isRecorded &&
                            currentMember != null &&
                            (currentMember.role.canManageMembers ||
                                rep.createdBy == currentUserId);
                        final directionTitle = _repaymentDirectionTitle(
                          rep: rep,
                          currentMemberId: currentMember?.id,
                          fromName: fromName,
                          toName: toName,
                        );
                        final amountLabel = _repaymentAmountLabel(
                          rep: rep,
                          currentMemberId: currentMember?.id,
                        );
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              rep.status.isCancelled
                                  ? Icons.cancel_outlined
                                  : Icons.payments_outlined,
                            ),
                            title: Text(directionTitle),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(amountLabel),
                                Text(
                                  StatementFormatters.formatTimestampUtc(
                                    rep.occurredAt,
                                  ),
                                ),
                                if (rep.description != null &&
                                    rep.description!.trim().isNotEmpty)
                                  Text(rep.description!),
                                Text(
                                  rep.status.dbValue,
                                  style: TextStyle(
                                    color: rep.status.isCancelled
                                        ? Theme.of(context).colorScheme.error
                                        : Theme.of(context)
                                            .colorScheme
                                            .primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  rep.amount.formatInr(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        decoration: rep.status.isCancelled
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                ),
                                if (canCancel)
                                  PopupMenuButton<String>(
                                    tooltip: 'Repayment actions',
                                    enabled: !repaymentActionState.isSubmitting,
                                    onSelected: (value) {
                                      if (value == 'cancel') {
                                        _confirmCancelRepayment(
                                          context,
                                          ref,
                                          rep,
                                          fromName: fromName,
                                          toName: toName,
                                        );
                                      }
                                    },
                                    itemBuilder: (ctx) => const [
                                      PopupMenuItem(
                                        value: 'cancel',
                                        child: Text('Cancel Repayment'),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _memberName(
    Map<String, FlatMember> byId,
    String memberId,
  ) {
    final m = byId[memberId];
    if (m != null && m.fullName.trim().isNotEmpty) {
      return m.fullName.trim();
    }
    return 'FlatMaates Member';
  }

  /// Translates DB balance (`positive = owed`, `negative = owes`) into the
  /// current user's perspective.
  static String _roommatePerspectiveLabel(String name, int balancePaise) {
    if (balancePaise < 0) {
      return '$name owes you ${Money.fromPaise(-balancePaise).formatInr()}';
    }
    if (balancePaise > 0) {
      return 'You owe $name ${Money.fromPaise(balancePaise).formatInr()}';
    }
    return 'Settled';
  }

  static String _repaymentDirectionTitle({
    required PersonalRepayment rep,
    required String? currentMemberId,
    required String fromName,
    required String toName,
  }) {
    if (currentMemberId != null) {
      if (rep.toMemberId == currentMemberId) return '$fromName → You';
      if (rep.fromMemberId == currentMemberId) return 'You → $toName';
    }
    return '$fromName → $toName';
  }

  static String _repaymentAmountLabel({
    required PersonalRepayment rep,
    required String? currentMemberId,
  }) {
    final formatted = rep.amount.formatInr();
    if (currentMemberId != null) {
      if (rep.toMemberId == currentMemberId) return '$formatted received';
      if (rep.fromMemberId == currentMemberId) return '$formatted paid';
    }
    return formatted;
  }

  static String _transactionDirectionTitle({
    required PersonalTransaction tx,
    required String? currentMemberId,
    required String fromName,
    required String toName,
  }) {
    if (currentMemberId != null) {
      if (tx.fromMemberId == currentMemberId) return 'You gave $toName';
      if (tx.toMemberId == currentMemberId) return '$fromName gave you';
    }
    return '$fromName → $toName';
  }

  static String _outstandingPerspectiveLabel({
    required PersonalOutstanding outstanding,
    required String? currentMemberId,
    required String debtorName,
    required String creditorName,
  }) {
    final amountStr = outstanding.outstanding.formatInr();
    if (currentMemberId != null) {
      if (outstanding.creditorMemberId == currentMemberId) {
        return '$debtorName\nowes you $amountStr';
      }
      if (outstanding.debtorMemberId == currentMemberId) {
        return 'You owe $creditorName $amountStr';
      }
    }
    return '$debtorName owes $creditorName $amountStr';
  }

  void _openCreateRepayment(
    BuildContext context,
    PersonalOutstanding outstanding,
  ) {
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        '/flats/$flatId/personal-ledger/repay',
        extra: {
          'debtorMemberId': outstanding.debtorMemberId,
          'creditorMemberId': outstanding.creditorMemberId,
          'outstandingPaise': outstanding.outstandingPaise,
        },
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreatePersonalRepaymentScreen(
          flatId: flatId,
          debtorMemberId: outstanding.debtorMemberId,
          creditorMemberId: outstanding.creditorMemberId,
          outstandingPaise: outstanding.outstandingPaise,
        ),
      ),
    );
  }

  Future<void> _confirmCancelRepayment(
    BuildContext context,
    WidgetRef ref,
    PersonalRepayment rep, {
    required String fromName,
    required String toName,
  }) async {
    final amountStr = rep.amount.formatInr();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this repayment?'),
        content: Text(
          '$amountStr from $fromName to $toName\n\nCancelling it will restore $amountStr to the outstanding balance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancel Repayment'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(personalRepaymentsControllerProvider.notifier)
          .cancelRepayment(flatId: flatId, repaymentId: rep.id);
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    PersonalTransaction tx,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this personal transaction?'),
        content: const Text(
          'This will mark the transaction as cancelled.\nThe transaction will remain in history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Transaction'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancel Transaction'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(personalTransactionsControllerProvider.notifier)
          .cancelTransaction(flatId: flatId, transactionId: tx.id);
    }
  }
}

class _MyPersonalPositionCard extends StatelessWidget {
  const _MyPersonalPositionCard({required this.balance});

  final PersonalBalance? balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = balance;
    final headline = switch (b?.balancePaise ?? 0) {
      > 0 => 'You are owed ${Money.fromPaise(b!.balancePaise).formatInr()}',
      < 0 => 'You owe ${Money.fromPaise(-b!.balancePaise).formatInr()}',
      _ => 'Settled',
    };
    final given = (b?.moneyGiven ?? Money.zero).formatInr();
    final received = (b?.moneyReceived ?? Money.zero).formatInr();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Personal Position', style: theme.textTheme.labelLarge),
            Text(
              'Transaction-only net position (before repayments)',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(headline, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Given', style: theme.textTheme.bodySmall),
                      Text(given, style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Received', style: theme.textTheme.bodySmall),
                      Text(received, style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
