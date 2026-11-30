import '../../../core/result/result.dart';
import '../domain/monthly_closing_run.dart';
import '../domain/monthly_statement_models.dart';

/// Repository contract for Monthly Statements.
///
/// PostgreSQL (`generate_monthly_statement` / `finalize_monthly_statement`)
/// is the sole authority for statement generation and finalization.
abstract interface class MonthlyStatementsRepository {
  Future<Result<List<MonthlyStatement>>> listStatementsForFlat(String flatId);

  Future<Result<MonthlyStatementDetail?>> getStatementDetail({
    required String flatId,
    required BillingMonth billingMonth,
  });

  /// Online-only authoritative RPC: generates or refreshes a DRAFT statement.
  Future<Result<MonthlyStatement>> generateStatement({
    required String flatId,
    required BillingMonth billingMonth,
  });

  /// Online-only authoritative RPC: locks a DRAFT statement as FINALIZED.
  Future<Result<MonthlyStatement>> finalizeStatement({
    required String statementId,
  });

  /// Lists server-side closing runs for OWNER/ADMIN diagnostics.
  Future<Result<List<MonthlyClosingRun>>> listClosingRunsForFlat(String flatId);

  /// Online-only authoritative RPC: runs reconciliation and closes an eligible month.
  Future<Result<MonthlyClosingRun>> closeFlatMonth({
    required String flatId,
    required BillingMonth billingMonth,
  });
}
