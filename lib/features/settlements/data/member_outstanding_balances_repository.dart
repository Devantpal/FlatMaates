import '../../../core/result/result.dart';
import '../domain/member_outstanding_balance_models.dart';

/// Read-only repository contract for reconciled outstanding balances (Phase 4.3).
abstract interface class MemberOutstandingBalancesRepository {
  Future<Result<List<MemberOutstandingBalance>>> getOutstandingBalancesForFlat(
    String flatId,
  );

  Future<Result<MemberOutstandingBalance?>> getOutstandingBalanceForMember({
    required String flatId,
    required String memberId,
  });
}
