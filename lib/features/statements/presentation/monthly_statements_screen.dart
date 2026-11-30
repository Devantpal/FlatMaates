import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/canonical_statement_dto.dart';
import '../domain/monthly_closing_run.dart';
import '../domain/monthly_statement_models.dart';
import 'monthly_statements_provider.dart';

class MonthlyStatementsScreen extends ConsumerStatefulWidget {
  const MonthlyStatementsScreen({
    required this.flatId,
    this.initialMonth,
    this.nowUtc,
    super.key,
  });

  final String flatId;
  final BillingMonth? initialMonth;
  final DateTime? nowUtc;

  @override
  ConsumerState<MonthlyStatementsScreen> createState() =>
      _MonthlyStatementsScreenState();
}

class _MonthlyStatementsScreenState
    extends ConsumerState<MonthlyStatementsScreen> {
  late BillingMonth _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth =
        widget.initialMonth ?? BillingMonth.fromDate(DateTime.now().toUtc());
  }

  @override
  Widget build(BuildContext context) {
    final statementsAsync = ref.watch(flatStatementsProvider(widget.flatId));
    final closingRunsAsync = ref.watch(flatClosingRunsProvider(widget.flatId));
    final membersAsync = ref.watch(flatMembersProvider(widget.flatId));
    final actionState = ref.watch(monthlyStatementsControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    final members = membersAsync.value ?? const <FlatMember>[];
    final currentMember = members
        .where((m) => m.userId == currentUserId && m.status.isActive)
        .firstOrNull;
    final canManageStatements =
        currentMember != null && currentMember.role.canManageMembers;

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly Statements')),
      body: statementsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load monthly statements.';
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
                      ref.invalidate(flatStatementsProvider(widget.flatId));
                      ref.invalidate(flatMembersProvider(widget.flatId));
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (statements) {
          final selectedStmt = statements
              .where((s) => s.billingMonth == _selectedMonth)
              .firstOrNull;
          final closingRuns =
              closingRunsAsync.value ?? const <MonthlyClosingRun>[];
          final selectedRun = closingRuns
              .where((r) => r.billingMonth == _selectedMonth)
              .firstOrNull;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(flatStatementsProvider(widget.flatId));
              ref.invalidate(flatClosingRunsProvider(widget.flatId));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _MonthSelectorCard(
                  selectedMonth: _selectedMonth,
                  onPrevious: () => setState(
                    () => _selectedMonth = _selectedMonth.previous(),
                  ),
                  onNext: () => setState(
                    () => _selectedMonth = _selectedMonth.next(),
                  ),
                ),
                const SizedBox(height: 12),
                _MonthlyClosingCard(
                  month: _selectedMonth,
                  statement: selectedStmt,
                  run: selectedRun,
                  canManageStatements: canManageStatements,
                  isSubmitting: actionState.isSubmitting,
                  nowUtc: widget.nowUtc,
                  onCloseMonth: () => ref
                      .read(monthlyStatementsControllerProvider.notifier)
                      .closeMonth(
                        flatId: widget.flatId,
                        billingMonth: _selectedMonth,
                      ),
                ),
                if (actionState.failure != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        actionState.failure!.userMessage,
                        style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _SelectedMonthCard(
                  flatId: widget.flatId,
                  month: _selectedMonth,
                  statement: selectedStmt,
                  canManageStatements: canManageStatements,
                  isSubmitting: actionState.isSubmitting,
                  onGenerate: () => ref
                      .read(monthlyStatementsControllerProvider.notifier)
                      .generateStatement(
                        flatId: widget.flatId,
                        billingMonth: _selectedMonth,
                      ),
                  onFinalize: selectedStmt == null
                      ? null
                      : () => ref
                          .read(monthlyStatementsControllerProvider.notifier)
                          .finalizeStatement(
                            flatId: widget.flatId,
                            billingMonth: _selectedMonth,
                            statementId: selectedStmt.id,
                          ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Statement History',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (statements.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No monthly statements available yet.'),
                    ),
                  )
                else
                  ...statements.map(
                    (s) => Card(
                      child: ListTile(
                        leading: Icon(
                          s.status.isFinalized
                              ? Icons.lock_outline
                              : Icons.edit_note,
                        ),
                        title: Text(s.billingMonth.value),
                        subtitle: Text(
                          'Expenses ${s.totalExpense.formatInr()} • '
                          'Settled ${s.totalCompletedSettlement.formatInr()}',
                        ),
                        trailing: _StatementStatusChip(status: s.status),
                        onTap: () => context.push(
                          '/flats/${widget.flatId}/statements/${s.billingMonth.value}',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MonthSelectorCard extends StatelessWidget {
  const _MonthSelectorCard({
    required this.selectedMonth,
    required this.onPrevious,
    required this.onNext,
  });

  final BillingMonth selectedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Previous Month',
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left),
            ),
            Column(
              children: [
                Text(
                  'Billing Period (UTC)',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                Text(
                  selectedMonth.value,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            IconButton(
              tooltip: 'Next Month',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedMonthCard extends StatelessWidget {
  const _SelectedMonthCard({
    required this.flatId,
    required this.month,
    required this.statement,
    required this.canManageStatements,
    required this.isSubmitting,
    required this.onGenerate,
    required this.onFinalize,
  });

  final String flatId;
  final BillingMonth month;
  final MonthlyStatement? statement;
  final bool canManageStatements;
  final bool isSubmitting;
  final VoidCallback onGenerate;
  final VoidCallback? onFinalize;

  @override
  Widget build(BuildContext context) {
    final stmt = statement;
    if (stmt == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'No statement generated for ${month.value}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                canManageStatements
                    ? 'Generate a draft statement from authoritative expenses, ledger entries, and completed settlements.'
                    : 'Only finalized statements are visible to members.',
              ),
              if (canManageStatements) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: isSubmitting ? null : onGenerate,
                  icon: const Icon(Icons.summarize_outlined),
                  label: Text(
                    isSubmitting ? 'Generating...' : 'Generate Statement',
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Statement ${stmt.billingMonth.value}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                _StatementStatusChip(status: stmt.status),
              ],
            ),
            const SizedBox(height: 10),
            Text('Total Expenses: ${stmt.totalExpense.formatInr()}'),
            Text(
              'Completed Settlements: ${stmt.totalCompletedSettlement.formatInr()}',
            ),
            Text(
              'Closing Net Balance: ${stmt.closingNetBalance.formatInr()}',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => context.push(
                    '/flats/$flatId/statements/${stmt.billingMonth.value}',
                  ),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('View Details'),
                ),
                if (canManageStatements && stmt.status.isDraft) ...[
                  OutlinedButton(
                    onPressed: isSubmitting ? null : onGenerate,
                    child: const Text('Refresh Draft'),
                  ),
                  FilledButton.icon(
                    onPressed: isSubmitting ? null : onFinalize,
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Finalize'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatementStatusChip extends StatelessWidget {
  const _StatementStatusChip({required this.status});

  final StatementStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isFinal = status.isFinalized;
    return Chip(
      label: Text(status.dbValue),
      backgroundColor:
          isFinal ? scheme.primaryContainer : scheme.secondaryContainer,
      labelStyle: TextStyle(
        color: isFinal
            ? scheme.onPrimaryContainer
            : scheme.onSecondaryContainer,
        fontWeight: FontWeight.w600,
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _MonthlyClosingCard extends StatelessWidget {
  const _MonthlyClosingCard({
    required this.month,
    required this.statement,
    required this.run,
    required this.canManageStatements,
    required this.isSubmitting,
    required this.nowUtc,
    required this.onCloseMonth,
  });

  final BillingMonth month;
  final MonthlyStatement? statement;
  final MonthlyClosingRun? run;
  final bool canManageStatements;
  final bool isSubmitting;
  final DateTime? nowUtc;
  final VoidCallback onCloseMonth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = MonthlyClosingEligibility.resolve(
      month: month,
      statement: statement,
      run: run,
      nowUtc: nowUtc,
    );
    final monthLabel = StatementFormatters.formatMonthYear(month);

    final (statusText, detailText, badgeBg, badgeFg) = switch (state) {
      ClosingDisplayState.finalized => (
          'Finalized',
          'Closed: ${StatementFormatters.formatTimestampUtc(statement!.finalizedAt ?? statement!.generatedAt)}',
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
        ),
      ClosingDisplayState.open => (
          'Open',
          'Closes: ${StatementFormatters.formatTimestampUtc(month.periodEndUtc)}',
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
        ),
      ClosingDisplayState.failed => (
          'Closing Failed',
          run?.failureReason ?? 'Reconciliation check failed',
          scheme.errorContainer,
          scheme.onErrorContainer,
        ),
      ClosingDisplayState.readyToClose => (
          'Ready to Close',
          'Eligible for monthly closing and finalization.',
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer,
        ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Monthly Closing', style: theme.textTheme.titleMedium),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusText,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(monthLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              state == ClosingDisplayState.failed
                  ? 'Reason: $detailText'
                  : detailText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: state == ClosingDisplayState.failed
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
            if (canManageStatements &&
                (state == ClosingDisplayState.readyToClose ||
                    state == ClosingDisplayState.failed)) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: isSubmitting ? null : onCloseMonth,
                icon: Icon(
                  state == ClosingDisplayState.failed
                      ? Icons.refresh
                      : Icons.lock_clock_outlined,
                ),
                label: Text(
                  isSubmitting
                      ? 'Closing...'
                      : state == ClosingDisplayState.failed
                          ? 'Retry Closing'
                          : 'Close Month',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
