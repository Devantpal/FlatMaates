import '../../../core/result/result.dart';
import '../domain/personal_outstanding.dart';
import '../domain/personal_repayment.dart';

/// Repository contract for personal repayments and repayment-adjusted
/// outstanding balances.
///
/// Note on balance views:
/// - `PersonalTransactionsRepository.getPersonalBalances` reads
///   `public.personal_balances`, which is transaction-only.
/// - [getPersonalOutstandingBalances] reads `public.personal_outstanding_balances`,
///   which is repayment-adjusted (`personal_transactions` minus `personal_repayments`).
abstract interface class PersonalRepaymentsRepository {
  Future<Result<List<PersonalRepayment>>> getPersonalRepayments(String flatId);

  Future<Result<List<PersonalOutstanding>>> getPersonalOutstandingBalances(
    String flatId,
  );

  Future<Result<PersonalRepayment>> createPersonalRepayment({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  });

  Future<Result<PersonalRepayment>> cancelPersonalRepayment(
    String repaymentId,
  );
}
