import '../../../core/result/result.dart';
import '../domain/member_balance.dart';

/// Read-only repository contract for derived Member Balances (Phase 4.1).
///
/// Balances are derived from immutable `ledger_entries`; no write methods exist.
abstract interface class MemberBalancesRepository {
  Future<Result<List<MemberBalance>>> getBalancesForFlat(String flatId);

  Future<Result<MemberBalance?>> getBalanceForMember({
    required String flatId,
    required String memberId,
  });
}
