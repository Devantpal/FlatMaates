import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/statements/data/monthly_statements_repository.dart';
import 'package:flatmaates/features/statements/domain/monthly_closing_run.dart';
import 'package:flatmaates/features/statements/domain/monthly_statement_models.dart';
import 'package:flatmaates/features/statements/presentation/monthly_statements_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStatementsRepo implements MonthlyStatementsRepository {
  final Map<String, MonthlyStatementDetail> _store = {};

  @override
  Future<Result<List<MonthlyStatement>>> listStatementsForFlat(
    String flatId,
  ) async {
    final list = _store.values
        .map((d) => d.statement)
        .where((s) => s.flatId == flatId)
        .toList()
      ..sort((a, b) => b.billingMonth.value.compareTo(a.billingMonth.value));
    return Success<List<MonthlyStatement>>(list);
  }

  @override
  Future<Result<MonthlyStatementDetail?>> getStatementDetail({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    return Success<MonthlyStatementDetail?>(
      _store['$flatId:${billingMonth.value}'],
    );
  }

  @override
  Future<Result<MonthlyStatement>> generateStatement({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    final key = '$flatId:${billingMonth.value}';
    final existing = _store[key];
    if (existing != null && existing.statement.status.isFinalized) {
      return const Failure<MonthlyStatement>(
        ValidationError(
          userMessage: 'Statement is already finalized.',
          developerMessage: 'Cannot regenerate finalized statement',
        ),
      );
    }

    final stmt = MonthlyStatement(
      id: 'stmt-${billingMonth.value}',
      flatId: flatId,
      billingMonth: billingMonth,
      periodStartAt: billingMonth.periodStartUtc,
      periodEndAt: billingMonth.periodEndUtc,
      status: StatementStatus.draft,
      generatedAt: DateTime.utc(2026, 12, 1),
      generatedBy: 'u-owner',
      totalExpensePaise: 1400,
      totalCreditsPaise: 1400,
      totalDebitsPaise: 1400,
      totalCompletedSettlementPaise: 300,
      totalPendingSettlementPaise: 200,
      totalCancelledSettlementPaise: 150,
      closingNetBalancePaise: 0,
    );
    _store[key] = MonthlyStatementDetail(
      statement: stmt,
      categories: [
        StatementCategorySummary(
          id: 'cat-1',
          statementId: stmt.id,
          flatId: flatId,
          category: ExpenseCategory.electricity,
          totalPaise: 1000,
          expenseCount: 1,
        ),
        StatementCategorySummary(
          id: 'cat-2',
          statementId: stmt.id,
          flatId: flatId,
          category: ExpenseCategory.wifi,
          totalPaise: 400,
          expenseCount: 1,
        ),
      ],
      members: [
        StatementMemberSummary(
          id: 'mem-1',
          statementId: stmt.id,
          flatId: flatId,
          memberId: 'm-owner',
          totalPaidPaise: 1400,
          totalSharePaise: 500,
          netPositionPaise: 900,
          settlementPaidPaise: 0,
          settlementReceivedPaise: 300,
          closingOutstandingPaise: 600,
        ),
        StatementMemberSummary(
          id: 'mem-2',
          statementId: stmt.id,
          flatId: flatId,
          memberId: 'm-member',
          totalPaidPaise: 0,
          totalSharePaise: 900,
          netPositionPaise: -900,
          settlementPaidPaise: 300,
          settlementReceivedPaise: 0,
          closingOutstandingPaise: -600,
        ),
      ],
    );
    return Success<MonthlyStatement>(stmt);
  }

  @override
  Future<Result<MonthlyStatement>> finalizeStatement({
    required String statementId,
  }) async {
    final entry = _store.entries
        .where((e) => e.value.statement.id == statementId)
        .firstOrNull;
    if (entry == null) {
      return const Failure<MonthlyStatement>(
        ValidationError(
          userMessage: 'Statement not found.',
          developerMessage: 'Missing statement',
        ),
      );
    }
    final old = entry.value.statement;
    if (old.status.isFinalized) {
      return const Failure<MonthlyStatement>(
        ValidationError(
          userMessage: 'Statement is already finalized.',
          developerMessage: 'Already finalized',
        ),
      );
    }
    final finalized = MonthlyStatement(
      id: old.id,
      flatId: old.flatId,
      billingMonth: old.billingMonth,
      periodStartAt: old.periodStartAt,
      periodEndAt: old.periodEndAt,
      status: StatementStatus.finalized,
      generatedAt: old.generatedAt,
      generatedBy: old.generatedBy,
      finalizedAt: DateTime.utc(2026, 12, 2),
      finalizedBy: 'u-owner',
      totalExpensePaise: old.totalExpensePaise,
      totalCreditsPaise: old.totalCreditsPaise,
      totalDebitsPaise: old.totalDebitsPaise,
      totalCompletedSettlementPaise: old.totalCompletedSettlementPaise,
      totalPendingSettlementPaise: old.totalPendingSettlementPaise,
      totalCancelledSettlementPaise: old.totalCancelledSettlementPaise,
      closingNetBalancePaise: old.closingNetBalancePaise,
    );
    _store[entry.key] = MonthlyStatementDetail(
      statement: finalized,
      categories: entry.value.categories,
      members: entry.value.members,
    );
    return Success<MonthlyStatement>(finalized);
  }

  @override
  Future<Result<List<MonthlyClosingRun>>> listClosingRunsForFlat(
    String flatId,
  ) async =>
      const Success<List<MonthlyClosingRun>>(<MonthlyClosingRun>[]);

  @override
  Future<Result<MonthlyClosingRun>> closeFlatMonth({
    required String flatId,
    required BillingMonth billingMonth,
  }) =>
      throw UnimplementedError();
}

void main() {
  group('BillingMonth & boundaries', () {
    test('validates YYYY-MM format and rejects invalid months/years', () {
      expect(BillingMonth.parse('2026-11').isSuccess, isTrue);
      expect(BillingMonth.parse('2026-00').isFailure, isTrue);
      expect(BillingMonth.parse('2026-13').isFailure, isTrue);
      expect(BillingMonth.parse('1999-11').isFailure, isTrue);
      expect(BillingMonth.parse('Nov 2026').isFailure, isTrue);
    });

    test('uses half-open UTC boundaries [start, nextMonthStart)', () {
      final nov = BillingMonth.of(2026, 11);
      expect(nov.periodStartUtc, DateTime.utc(2026, 11, 1));
      expect(nov.periodEndUtc, DateTime.utc(2026, 12, 1));

      expect(nov.containsUtc(DateTime.utc(2026, 11, 1, 0, 0, 0)), isTrue);
      expect(
        nov.containsUtc(DateTime.utc(2026, 11, 30, 23, 59, 59, 999)),
        isTrue,
      );
      expect(nov.containsUtc(DateTime.utc(2026, 12, 1, 0, 0, 0)), isFalse);
      expect(nov.previous().value, '2026-10');
      expect(nov.next().value, '2026-12');
      expect(BillingMonth.of(2026, 12).next().value, '2027-01');
    });
  });

  group('MonthlyStatementValidators & Controller', () {
    test('validates category, member, and zero-expense consistency', () async {
      final repo = _FakeStatementsRepo();
      final nov = BillingMonth.of(2026, 11);
      await repo.generateStatement(flatId: 'flat-1', billingMonth: nov);
      final detail = (await repo.getStatementDetail(
        flatId: 'flat-1',
        billingMonth: nov,
      ))
          .valueOrNull!;

      expect(
        MonthlyStatementValidators.validateConsistency(detail).isSuccess,
        isTrue,
      );

      final zeroMonth = MonthlyStatementDetail(
        statement: MonthlyStatement(
          id: 's-zero',
          flatId: 'flat-1',
          billingMonth: BillingMonth.of(2026, 10),
          periodStartAt: DateTime.utc(2026, 10, 1),
          periodEndAt: DateTime.utc(2026, 11, 1),
          status: StatementStatus.draft,
          generatedAt: DateTime.utc(2026, 11, 1),
          generatedBy: 'u-owner',
          totalExpensePaise: 0,
          totalCreditsPaise: 0,
          totalDebitsPaise: 0,
          totalCompletedSettlementPaise: 0,
          totalPendingSettlementPaise: 0,
          totalCancelledSettlementPaise: 0,
          closingNetBalancePaise: 0,
        ),
        categories: const [],
        members: const [],
      );
      expect(
        MonthlyStatementValidators.validateConsistency(zeroMonth).isSuccess,
        isTrue,
      );
    });

    test('controller generates, finalizes, and blocks regeneration of finalized statement', () async {
      final repo = _FakeStatementsRepo();
      final container = ProviderContainer(
        overrides: [
          monthlyStatementsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(monthlyStatementsControllerProvider.notifier);
      final nov = BillingMonth.of(2026, 11);

      final draft =
          await ctrl.generateStatement(flatId: 'flat-1', billingMonth: nov);
      expect(draft, isNotNull);
      expect(draft!.status, StatementStatus.draft);

      final finalized = await ctrl.finalizeStatement(
        flatId: 'flat-1',
        billingMonth: nov,
        statementId: draft.id,
      );
      expect(finalized, isNotNull);
      expect(finalized!.status, StatementStatus.finalized);

      final regenAttempt =
          await ctrl.generateStatement(flatId: 'flat-1', billingMonth: nov);
      expect(regenAttempt, isNull);
      expect(
        container.read(monthlyStatementsControllerProvider).failure,
        isA<ValidationError>(),
      );
    });
  });
}
