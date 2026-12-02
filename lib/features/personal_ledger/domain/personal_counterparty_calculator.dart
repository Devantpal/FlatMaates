import '../../members/domain/membership_models.dart';
import 'personal_balance.dart';
import 'personal_repayment.dart';
import 'personal_transaction.dart';

/// Per-counterparty personal ledger summary for a single flatmate pair.
final class CounterpartySummary {
  const CounterpartySummary({
    required this.member,
    required this.givenPaise,
    required this.receivedPaise,
    required this.repaidByThemPaise,
    required this.repaidByMePaise,
    required this.netBalancePaise,
    required this.entryCount,
  });

  final FlatMember member;
  final int givenPaise;
  final int receivedPaise;
  final int repaidByThemPaise;
  final int repaidByMePaise;

  /// Positive => counterparty owes current user.
  /// Negative => current user owes counterparty.
  final int netBalancePaise;
  final int entryCount;
}

/// Top-level personal ledger summary for the current member.
final class PersonalLedgerOverview {
  const PersonalLedgerOverview({
    required this.totalGivenPaise,
    required this.totalReceivedPaise,
    required this.totalOwedToMePaise,
    required this.totalIOwePaise,
    required this.netPositionPaise,
    required this.counterparties,
  });

  final int totalGivenPaise;
  final int totalReceivedPaise;
  final int totalOwedToMePaise;
  final int totalIOwePaise;
  final int netPositionPaise;
  final List<CounterpartySummary> counterparties;
}

/// Deterministic per-counterparty personal accounting calculator.
///
/// Never nets balances across different counterparties:
/// e.g. `You -> Rahul Rs 250` and `Amit -> You Rs 250` remain two separate
/// ₹250 obligations (`Owed To Me = ₹250`, `I Owe = ₹250`, `Net = ₹0`).
abstract final class PersonalCounterpartyCalculator {
  static PersonalLedgerOverview compute({
    required String? currentMemberId,
    required List<FlatMember> roommates,
    required List<PersonalTransaction> transactions,
    required List<PersonalRepayment> repayments,
    List<PersonalBalance> fallbackBalances = const [],
  }) {
    if (currentMemberId == null || currentMemberId.isEmpty) {
      return PersonalLedgerOverview(
        totalGivenPaise: 0,
        totalReceivedPaise: 0,
        totalOwedToMePaise: 0,
        totalIOwePaise: 0,
        netPositionPaise: 0,
        counterparties: roommates
            .map(
              (m) => CounterpartySummary(
                member: m,
                givenPaise: 0,
                receivedPaise: 0,
                repaidByThemPaise: 0,
                repaidByMePaise: 0,
                netBalancePaise: 0,
                entryCount: 0,
              ),
            )
            .toList(growable: false),
      );
    }

    final summaries = <CounterpartySummary>[];
    var totalGiven = 0;
    var totalReceived = 0;
    var totalOwedToMe = 0;
    var totalIOwe = 0;

    for (final other in roommates) {
      if (other.id == currentMemberId) continue;

      var given = 0;
      var received = 0;
      var count = 0;

      for (final tx in transactions) {
        final isPair = (tx.fromMemberId == currentMemberId &&
                tx.toMemberId == other.id) ||
            (tx.fromMemberId == other.id && tx.toMemberId == currentMemberId);
        if (!isPair) continue;
        count++;
        if (tx.status != PersonalTransactionStatus.recorded) continue;
        if (tx.fromMemberId == currentMemberId) {
          given += tx.amountPaise;
        } else {
          received += tx.amountPaise;
        }
      }

      var repaidByThem = 0;
      var repaidByMe = 0;
      for (final r in repayments) {
        final isPair = (r.fromMemberId == currentMemberId &&
                r.toMemberId == other.id) ||
            (r.fromMemberId == other.id && r.toMemberId == currentMemberId);
        if (!isPair) continue;
        if (r.status != PersonalRepaymentStatus.recorded) continue;
        if (r.fromMemberId == other.id) {
          repaidByThem += r.amountPaise;
        } else {
          repaidByMe += r.amountPaise;
        }
      }

      // Positive => other owes currentMember; Negative => currentMember owes other.
      var net = (given - repaidByThem) - (received - repaidByMe);
      if (transactions.isEmpty && fallbackBalances.isNotEmpty) {
        final fb = fallbackBalances.where((b) => b.memberId == other.id).firstOrNull;
        if (fb != null) {
          net = -fb.balancePaise;
        }
      }

      totalGiven += given;
      totalReceived += received;
      if (net > 0) {
        totalOwedToMe += net;
      } else if (net < 0) {
        totalIOwe += net.abs();
      }

      summaries.add(
        CounterpartySummary(
          member: other,
          givenPaise: given,
          receivedPaise: received,
          repaidByThemPaise: repaidByThem,
          repaidByMePaise: repaidByMe,
          netBalancePaise: net,
          entryCount: count,
        ),
      );
    }

    return PersonalLedgerOverview(
      totalGivenPaise: totalGiven,
      totalReceivedPaise: totalReceived,
      totalOwedToMePaise: totalOwedToMe,
      totalIOwePaise: totalIOwe,
      netPositionPaise: totalOwedToMe - totalIOwe,
      counterparties: summaries,
    );
  }
}
