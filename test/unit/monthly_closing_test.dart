import 'dart:async';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/statements/data/monthly_statements_repository.dart';
import 'package:flatmaates/features/statements/domain/monthly_closing_run.dart';
import 'package:flatmaates/features/statements/domain/monthly_statement_models.dart';
import 'package:flatmaates/features/statements/presentation/monthly_statements_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeClosingStatementsRepo implements MonthlyStatementsRepository {
  final Map<String, MonthlyStatement> _statements = {};
  final Map<String, MonthlyClosingRun> _runs = {};
  bool failNextClose = false;
  Completer<void>? closeGate;
  int closeCalls = 0;

  @override
  Future<Result<List<MonthlyStatement>>> listStatementsForFlat(
    String flatId,
  ) async =>
      Success<List<MonthlyStatement>>(
        _statements.values.where((s) => s.flatId == flatId).toList(),
      );

  @override
  Future<Result<List<MonthlyClosingRun>>> listClosingRunsForFlat(
    String flatId,
  ) async =>
      Success<List<MonthlyClosingRun>>(
        _runs.values.where((r) => r.flatId == flatId).toList(),
      );

  @override
  Future<Result<MonthlyClosingRun>> closeFlatMonth({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    closeCalls++;
    if (closeGate != null) {
      await closeGate!.future;
      closeGate = null;
    }

    final key = '$flatId:${billingMonth.value}';
    final existing = _statements[key];
    if (existing != null && existing.status.isFinalized) {
      return Success<MonthlyClosingRun>(_runs[key]!);
    }

    if (failNextClose) {
      final failed = MonthlyClosingRun(
        id: 'run-${billingMonth.value}',
        flatId: flatId,
        billingMonth: billingMonth,
        periodStartAt: billingMonth.periodStartUtc,
        periodEndAt: billingMonth.periodEndUtc,
        status: MonthlyClosingStatus.failed,
        executionContext: 'MANUAL',
        attemptCount: (_runs[key]?.attemptCount ?? 0) + 1,
        failureReason: 'Reconciliation check failed',
        completedAt: DateTime.utc(2026, 12, 1),
      );
      _runs[key] = failed;
      return Success<MonthlyClosingRun>(failed);
    }

    final stmt = MonthlyStatement(
      id: 'stmt-${billingMonth.value}',
      flatId: flatId,
      billingMonth: billingMonth,
      periodStartAt: billingMonth.periodStartUtc,
      periodEndAt: billingMonth.periodEndUtc,
      status: StatementStatus.finalized,
      generatedAt: DateTime.utc(2026, 12, 1),
      generatedBy: 'u-owner',
      finalizedAt: DateTime.utc(2026, 12, 1),
      finalizedBy: 'u-owner',
      totalExpensePaise: 1000,
      totalCreditsPaise: 1000,
      totalDebitsPaise: 1000,
      totalCompletedSettlementPaise: 0,
      totalPendingSettlementPaise: 0,
      totalCancelledSettlementPaise: 0,
      closingNetBalancePaise: 0,
    );
    _statements[key] = stmt;

    final finalized = MonthlyClosingRun(
      id: 'run-${billingMonth.value}',
      flatId: flatId,
      billingMonth: billingMonth,
      periodStartAt: billingMonth.periodStartUtc,
      periodEndAt: billingMonth.periodEndUtc,
      statementId: stmt.id,
      status: MonthlyClosingStatus.finalized,
      executionContext: 'MANUAL',
      attemptCount: (_runs[key]?.attemptCount ?? 0) + 1,
      completedAt: DateTime.utc(2026, 12, 1),
    );
    _runs[key] = finalized;
    return Success<MonthlyClosingRun>(finalized);
  }

  @override
  Future<Result<MonthlyStatementDetail?>> getStatementDetail({
    required String flatId,
    required BillingMonth billingMonth,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<MonthlyStatement>> generateStatement({
    required String flatId,
    required BillingMonth billingMonth,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<MonthlyStatement>> finalizeStatement({
    required String statementId,
  }) =>
      throw UnimplementedError();
}

void main() {
  group('MonthlyClosingEligibility', () {
    test('resolves open, readyToClose, failed, and finalized states accurately', () {
      final nov = BillingMonth.of(2026, 11);
      final openNow = DateTime.utc(2026, 11, 20);
      final closedNow = DateTime.utc(2026, 12, 1, 0, 1);

      expect(
        MonthlyClosingEligibility.resolve(
          month: nov,
          statement: null,
          run: null,
          nowUtc: openNow,
        ),
        ClosingDisplayState.open,
      );

      expect(
        MonthlyClosingEligibility.resolve(
          month: nov,
          statement: null,
          run: null,
          nowUtc: closedNow,
        ),
        ClosingDisplayState.readyToClose,
      );

      final failedRun = MonthlyClosingRun(
        id: 'r1',
        flatId: 'f1',
        billingMonth: nov,
        periodStartAt: nov.periodStartUtc,
        periodEndAt: nov.periodEndUtc,
        status: MonthlyClosingStatus.failed,
        executionContext: 'SCHEDULED',
        attemptCount: 1,
        failureReason: 'Reconciliation check failed',
        completedAt: closedNow,
      );

      expect(
        MonthlyClosingEligibility.resolve(
          month: nov,
          statement: null,
          run: failedRun,
          nowUtc: closedNow,
        ),
        ClosingDisplayState.failed,
      );

      final finalizedStmt = MonthlyStatement(
        id: 's1',
        flatId: 'f1',
        billingMonth: nov,
        periodStartAt: nov.periodStartUtc,
        periodEndAt: nov.periodEndUtc,
        status: StatementStatus.finalized,
        generatedAt: closedNow,
        generatedBy: 'u1',
        finalizedAt: closedNow,
        finalizedBy: 'u1',
        totalExpensePaise: 0,
        totalCreditsPaise: 0,
        totalDebitsPaise: 0,
        totalCompletedSettlementPaise: 0,
        totalPendingSettlementPaise: 0,
        totalCancelledSettlementPaise: 0,
        closingNetBalancePaise: 0,
      );

      expect(
        MonthlyClosingEligibility.resolve(
          month: nov,
          statement: finalizedStmt,
          run: failedRun,
          nowUtc: closedNow,
        ),
        ClosingDisplayState.finalized,
      );
    });
  });

  group('MonthlyStatementsController.closeMonth', () {
    test('handles failed closing without fake success, supports retry, and prevents duplicate concurrent closing', () async {
      final repo = _FakeClosingStatementsRepo()..failNextClose = true;
      final container = ProviderContainer(
        overrides: [
          monthlyStatementsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(monthlyStatementsControllerProvider.notifier);
      final nov = BillingMonth.of(2026, 11);

      // Failed reconciliation -> sets failure state (no fake success)
      final failRun = await ctrl.closeMonth(flatId: 'flat-1', billingMonth: nov);
      expect(failRun, isNotNull);
      expect(failRun!.status, MonthlyClosingStatus.failed);
      expect(
        container.read(monthlyStatementsControllerProvider).failure,
        isA<ValidationError>(),
      );

      // Retry succeeds + concurrent duplicate call is blocked
      repo.failNextClose = false;
      final gate = Completer<void>();
      repo.closeGate = gate;

      final f1 = ctrl.closeMonth(flatId: 'flat-1', billingMonth: nov);
      await Future<void>.delayed(Duration.zero);
      final dup = await ctrl.closeMonth(flatId: 'flat-1', billingMonth: nov);
      expect(dup, isNull);

      gate.complete();
      final okRun = await f1;
      expect(okRun, isNotNull);
      expect(okRun!.status, MonthlyClosingStatus.finalized);
      expect(repo.closeCalls, 2);
      expect(container.read(monthlyStatementsControllerProvider).failure, isNull);

      // Idempotent re-close keeps same statementId
      final secondRun = await ctrl.closeMonth(flatId: 'flat-1', billingMonth: nov);
      expect(secondRun!.statementId, okRun.statementId);
    });
  });
}
