import '../domain/member_outstanding_balance_models.dart';
import '../domain/settlement_suggestion.dart';

/// Pure, deterministic, integer-paise debt simplification engine.
///
/// Operates exclusively on authoritative [MemberOutstandingBalance] records
/// (derived from `public.member_outstanding_balances`) and produces advisory
/// [SettlementSuggestion] transfers that settle all non-zero balances.
///
/// Strategy & invariants:
/// - Zero balances (`outstandingBalancePaise == 0`) are excluded.
/// - Preserves the zero-sum invariant: `SUM(outstandingBalancePaise) == 0`,
///   so total debtor payable magnitude equals total creditor receivable magnitude.
/// - Uses a deterministic largest-first greedy matching strategy:
///   debtors and creditors are sorted by remaining magnitude descending, with
///   `memberId` ascending as a stable tie-breaker. Each step matches the
///   current debtor and creditor for `min(debtorRemaining, creditorRemaining)`.
/// - Runs in `O(n log n)` time and avoids unnecessary fragmented payments in
///   common cases; because finding the strict global minimum transfer count
///   across arbitrary partitions is NP-hard (subset-sum), this service does not
///   claim global minimum-transfer optimality for all possible inputs.
/// - All arithmetic uses integer paise (`int`) with zero rounding or floats.
class DebtSimplificationService {
  const DebtSimplificationService();

  List<SettlementSuggestion> simplify(
    List<MemberOutstandingBalance> balances,
  ) {
    final debtors = <_MemberPosition>[];
    final creditors = <_MemberPosition>[];

    var totalDebtPaise = 0;
    var totalCreditPaise = 0;

    for (final balance in balances) {
      final net = balance.outstandingBalancePaise;
      if (net < 0) {
        final payable = -net;
        totalDebtPaise += payable;
        debtors.add(_MemberPosition(balance.memberId, payable));
      } else if (net > 0) {
        totalCreditPaise += net;
        creditors.add(_MemberPosition(balance.memberId, net));
      }
    }

    if (totalDebtPaise != totalCreditPaise) {
      throw ArgumentError(
        'Outstanding balances must sum to zero '
        '(debt=$totalDebtPaise paise, credit=$totalCreditPaise paise).',
      );
    }

    if (debtors.isEmpty || creditors.isEmpty) {
      return const <SettlementSuggestion>[];
    }

    int comparePositions(_MemberPosition a, _MemberPosition b) {
      final amountCmp = b.remainingPaise.compareTo(a.remainingPaise);
      if (amountCmp != 0) return amountCmp;
      return a.memberId.compareTo(b.memberId);
    }

    debtors.sort(comparePositions);
    creditors.sort(comparePositions);

    final suggestions = <SettlementSuggestion>[];
    var dIndex = 0;
    var cIndex = 0;

    while (dIndex < debtors.length && cIndex < creditors.length) {
      final debtor = debtors[dIndex];
      final creditor = creditors[cIndex];

      final transferPaise = debtor.remainingPaise < creditor.remainingPaise
          ? debtor.remainingPaise
          : creditor.remainingPaise;

      if (transferPaise > 0) {
        suggestions.add(
          SettlementSuggestion(
            fromMemberId: debtor.memberId,
            toMemberId: creditor.memberId,
            amountPaise: transferPaise,
          ),
        );
        debtor.remainingPaise -= transferPaise;
        creditor.remainingPaise -= transferPaise;
      }

      if (debtor.remainingPaise == 0) {
        dIndex++;
      }
      if (creditor.remainingPaise == 0) {
        cIndex++;
      }
    }

    return List<SettlementSuggestion>.unmodifiable(suggestions);
  }
}

class _MemberPosition {
  _MemberPosition(this.memberId, this.remainingPaise);

  final String memberId;
  int remainingPaise;
}
