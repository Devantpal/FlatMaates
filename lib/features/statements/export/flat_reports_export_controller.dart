import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../bills/domain/bill_instance_models.dart';
import '../../bills/presentation/bill_instances_providers.dart';
import '../../expenses/domain/expense_models.dart';
import '../../expenses/presentation/expenses_providers.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../personal_ledger/domain/personal_balance.dart';
import '../../personal_ledger/domain/personal_repayment.dart';
import '../../personal_ledger/domain/personal_transaction.dart';
import '../../personal_ledger/providers/personal_repayments_providers.dart';
import '../../personal_ledger/providers/personal_transactions_providers.dart';
import '../../settlements/domain/member_outstanding_balance_models.dart';
import '../../settlements/domain/settlement_models.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import '../../settlements/presentation/settlements_providers.dart';
import 'flat_reports_pdf_generator.dart';
import '../presentation/monthly_statements_provider.dart';

enum ReportPeriodPreset {
  thisMonth('This Month'),
  lastMonth('Last Month'),
  last3Months('Last 3 Months'),
  last6Months('Last 6 Months'),
  thisYear('This Year'),
  customRange('Custom Range');

  const ReportPeriodPreset(this.label);
  final String label;

  (DateTime start, DateTime end) resolveRange({
    DateTime? nowUtc,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final now = (nowUtc ?? DateTime.now()).toUtc();
    return switch (this) {
      ReportPeriodPreset.thisMonth => (
          DateTime.utc(now.year, now.month, 1),
          DateTime.utc(now.year, now.month + 1, 1),
        ),
      ReportPeriodPreset.lastMonth => (
          DateTime.utc(now.year, now.month - 1, 1),
          DateTime.utc(now.year, now.month, 1),
        ),
      ReportPeriodPreset.last3Months => (
          DateTime.utc(now.year, now.month - 2, 1),
          DateTime.utc(now.year, now.month + 1, 1),
        ),
      ReportPeriodPreset.last6Months => (
          DateTime.utc(now.year, now.month - 5, 1),
          DateTime.utc(now.year, now.month + 1, 1),
        ),
      ReportPeriodPreset.thisYear => (
          DateTime.utc(now.year, 1, 1),
          DateTime.utc(now.year + 1, 1, 1),
        ),
      ReportPeriodPreset.customRange => (
          (customStart ?? DateTime.utc(now.year, now.month, 1)).toUtc(),
          (customEnd ?? now).toUtc().add(const Duration(days: 1)),
        ),
    };
  }
}

final flatReportsPdfGeneratorProvider = Provider<FlatReportsPdfGenerator>(
  (ref) => const FlatReportsPdfGenerator(),
);

final class FlatReportsExportState {
  const FlatReportsExportState({
    this.isExporting = false,
    this.failure,
  });

  final bool isExporting;
  final AppFailure? failure;
}

final flatReportsExportControllerProvider =
    NotifierProvider<FlatReportsExportController, FlatReportsExportState>(
  FlatReportsExportController.new,
);

class FlatReportsExportController extends Notifier<FlatReportsExportState> {
  @override
  FlatReportsExportState build() => const FlatReportsExportState();

  Future<Result<void>> exportSharedStatementPdf({
    required String flatId,
    required String periodLabel,
    DateTime? startUtc,
    DateTime? endUtc,
  }) async {
    if (state.isExporting) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'A PDF export is already in progress.',
          developerMessage: 'Duplicate export blocked',
        ),
      );
    }
    state = const FlatReportsExportState(isExporting: true);
    try {
      final flatName =
          ref.read(flatDetailProvider(flatId)).value?.name ?? 'FlatMaates Flat';
      final members =
          ref.read(flatMembersProvider(flatId)).value ?? const <FlatMember>[];
      final allExpenses =
          ref.read(flatExpensesProvider(flatId)).value ?? const <Expense>[];
      final expenses = _filterByDate(
        allExpenses,
        (e) => e.occurredAt,
        startUtc,
        endUtc,
      );
      final balances =
          ref.read(outstandingBalancesForFlatProvider(flatId)).value ??
              const <MemberOutstandingBalance>[];
      final allSettlements =
          ref.read(flatSettlementsProvider(flatId)).value ??
              const <Settlement>[];
      final settlements = _filterByDate(
        allSettlements,
        (s) => s.confirmedAt ?? s.initiatedAt,
        startUtc,
        endUtc,
      );
      final allBills =
          ref.read(flatBillInstancesProvider(flatId)).value ??
              const <BillInstance>[];
      final bills = _filterByDate(allBills, (b) => b.dueDate, startUtc, endUtc);

      final bytes = await ref
          .read(flatReportsPdfGeneratorProvider)
          .generateSharedStatementPdf(
            flatName: flatName,
            periodLabel: periodLabel,
            expenses: expenses,
            members: members,
            balances: balances,
            settlements: settlements,
            bills: bills,
          );

      final res = await ref.read(statementShareServiceProvider).sharePdf(
            pdfBytes: bytes,
            fileName: 'flatmaates_shared_${_slug(periodLabel)}.pdf',
            subject: 'FlatMaates Shared Statement ($periodLabel)',
            text: 'Shared financial statement for $flatName ($periodLabel).',
          );

      if (res.isSuccess) {
        await _auditExport(flatId, 'PDF_STATEMENT_GENERATED', periodLabel);
        state = const FlatReportsExportState();
      } else {
        state = FlatReportsExportState(failure: res.failureOrNull);
      }
      return res;
    } catch (e, st) {
      final f = UnknownError(
        userMessage: 'Unable to generate Shared Statement PDF.',
        developerMessage: e.toString(),
        cause: e,
        stackTrace: st,
      );
      state = FlatReportsExportState(failure: f);
      return Failure<void>(f);
    }
  }

  Future<Result<void>> exportPersonalStatementPdf({
    required String flatId,
    required String periodLabel,
    DateTime? startUtc,
    DateTime? endUtc,
  }) async {
    if (state.isExporting) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'A PDF export is already in progress.',
          developerMessage: 'Duplicate export blocked',
        ),
      );
    }
    state = const FlatReportsExportState(isExporting: true);
    try {
      final flatName =
          ref.read(flatDetailProvider(flatId)).value?.name ?? 'FlatMaates Flat';
      final members =
          ref.read(flatMembersProvider(flatId)).value ?? const <FlatMember>[];
      final currentUserId = ref.read(authStateStreamProvider).value?.id;
      final currentMember = members
          .where((m) => m.userId == currentUserId && m.status.isActive)
          .firstOrNull;
      final memberId = currentMember?.id ?? '';
      final memberName = currentMember?.fullName ?? 'Member';

      final allTx = ref.read(flatPersonalTransactionsProvider(flatId)).value ??
          const <PersonalTransaction>[];
      final tx = _filterByDate(allTx, (t) => t.occurredAt, startUtc, endUtc);
      final allRepay = ref.read(personalRepaymentsProvider(flatId)).value ??
          const <PersonalRepayment>[];
      final repay = _filterByDate(
        allRepay,
        (r) => r.occurredAt,
        startUtc,
        endUtc,
      );
      final balances = ref.read(personalBalancesProvider(flatId)).value ??
          const <PersonalBalance>[];

      final bytes = await ref
          .read(flatReportsPdfGeneratorProvider)
          .generatePersonalStatementPdf(
            flatName: flatName,
            memberName: memberName,
            currentMemberId: memberId,
            periodLabel: periodLabel,
            transactions: tx,
            repayments: repay,
            personalBalances: balances,
            members: members,
          );

      final res = await ref.read(statementShareServiceProvider).sharePdf(
            pdfBytes: bytes,
            fileName: 'flatmaates_personal_${_slug(periodLabel)}.pdf',
            subject: 'FlatMaates Personal Statement ($periodLabel)',
            text: 'Personal statement for $memberName in $flatName ($periodLabel).',
          );

      if (res.isSuccess) {
        await _auditExport(
          flatId,
          'PDF_PERSONAL_STATEMENT_GENERATED',
          periodLabel,
        );
        state = const FlatReportsExportState();
      } else {
        state = FlatReportsExportState(failure: res.failureOrNull);
      }
      return res;
    } catch (e, st) {
      final f = UnknownError(
        userMessage: 'Unable to generate Personal Statement PDF.',
        developerMessage: e.toString(),
        cause: e,
        stackTrace: st,
      );
      state = FlatReportsExportState(failure: f);
      return Failure<void>(f);
    }
  }

  Future<Result<void>> exportAnalyticsReportPdf({
    required String flatId,
    required String periodLabel,
    DateTime? startUtc,
    DateTime? endUtc,
  }) async {
    if (state.isExporting) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'A PDF export is already in progress.',
          developerMessage: 'Duplicate export blocked',
        ),
      );
    }
    state = const FlatReportsExportState(isExporting: true);
    try {
      final flatName =
          ref.read(flatDetailProvider(flatId)).value?.name ?? 'FlatMaates Flat';
      final members =
          ref.read(flatMembersProvider(flatId)).value ?? const <FlatMember>[];
      final currentUserId = ref.read(authStateStreamProvider).value?.id;
      final currentMember = members
          .where((m) => m.userId == currentUserId && m.status.isActive)
          .firstOrNull;

      final allExpenses =
          ref.read(flatExpensesProvider(flatId)).value ?? const <Expense>[];
      final expenses = _filterByDate(
        allExpenses,
        (e) => e.occurredAt,
        startUtc,
        endUtc,
      );
      final balances =
          ref.read(outstandingBalancesForFlatProvider(flatId)).value ??
              const <MemberOutstandingBalance>[];
      final allSettlements =
          ref.read(flatSettlementsProvider(flatId)).value ??
              const <Settlement>[];
      final settlements = _filterByDate(
        allSettlements,
        (s) => s.confirmedAt ?? s.initiatedAt,
        startUtc,
        endUtc,
      );
      final allPersonalTx =
          ref.read(flatPersonalTransactionsProvider(flatId)).value ??
              const <PersonalTransaction>[];
      final personalTx = _filterByDate(
        allPersonalTx,
        (t) => t.occurredAt,
        startUtc,
        endUtc,
      );
      final allRepay = ref.read(personalRepaymentsProvider(flatId)).value ??
          const <PersonalRepayment>[];
      final repay = _filterByDate(
        allRepay,
        (r) => r.occurredAt,
        startUtc,
        endUtc,
      );
      final allBills =
          ref.read(flatBillInstancesProvider(flatId)).value ??
              const <BillInstance>[];
      final bills = _filterByDate(allBills, (b) => b.dueDate, startUtc, endUtc);

      final bytes = await ref
          .read(flatReportsPdfGeneratorProvider)
          .generateAnalyticsReportPdf(
            flatName: flatName,
            periodLabel: periodLabel,
            expenses: expenses,
            members: members,
            balances: balances,
            settlements: settlements,
            personalTransactions: personalTx,
            personalRepayments: repay,
            bills: bills,
            currentMemberId: currentMember?.id ?? '',
          );

      final res = await ref.read(statementShareServiceProvider).sharePdf(
            pdfBytes: bytes,
            fileName: 'flatmaates_analytics_${_slug(periodLabel)}.pdf',
            subject: 'FlatMaates Analytics Report ($periodLabel)',
            text: 'Analytics report for $flatName ($periodLabel).',
          );

      if (res.isSuccess) {
        await _auditExport(flatId, 'PDF_ANALYTICS_GENERATED', periodLabel);
        state = const FlatReportsExportState();
      } else {
        state = FlatReportsExportState(failure: res.failureOrNull);
      }
      return res;
    } catch (e, st) {
      final f = UnknownError(
        userMessage: 'Unable to generate Analytics Report PDF.',
        developerMessage: e.toString(),
        cause: e,
        stackTrace: st,
      );
      state = FlatReportsExportState(failure: f);
      return Failure<void>(f);
    }
  }

  List<T> _filterByDate<T>(
    List<T> items,
    DateTime Function(T) getDate,
    DateTime? startUtc,
    DateTime? endUtc,
  ) {
    if (startUtc == null || endUtc == null) return items;
    return items.where((item) {
      final dt = getDate(item).toUtc();
      return !dt.isBefore(startUtc) && dt.isBefore(endUtc);
    }).toList();
  }

  String _slug(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  Future<void> _auditExport(
    String flatId,
    String action,
    String periodLabel,
  ) async {
    final client = ref.read(supabaseClientProvider);
    if (client == null) return;
    try {
      await client.rpc(
        'log_pdf_export_event',
        params: {
          'p_flat_id': flatId,
          'p_action': action,
          'p_metadata': {'period': periodLabel},
        },
      );
    } catch (_) {
      // Non-blocking best-effort audit trail.
    }
  }
}
