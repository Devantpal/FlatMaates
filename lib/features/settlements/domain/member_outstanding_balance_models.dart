/// Immutable read-only reconciled balance for an active flat member.
///
/// Authoritative values come from `public.member_outstanding_balances` VIEW:
/// `outstandingBalancePaise = ledgerBalancePaise + settlementPaidPaise - settlementReceivedPaise`.
final class MemberOutstandingBalance {
  const MemberOutstandingBalance({
    required this.flatId,
    required this.memberId,
    required this.ledgerCreditPaise,
    required this.ledgerDebitPaise,
    required this.ledgerBalancePaise,
    required this.settlementPaidPaise,
    required this.settlementReceivedPaise,
    required this.outstandingBalancePaise,
  });

  factory MemberOutstandingBalance.fromJson(Map<String, dynamic> json) {
    final credit = (json['ledger_credit_paise'] as num).toInt();
    final debit = (json['ledger_debit_paise'] as num).toInt();
    final ledgerBal = json['ledger_balance_paise'] == null
        ? credit - debit
        : (json['ledger_balance_paise'] as num).toInt();
    final paid = (json['settlement_paid_paise'] as num).toInt();
    final received = (json['settlement_received_paise'] as num).toInt();
    final outstanding = json['outstanding_balance_paise'] == null
        ? ledgerBal + paid - received
        : (json['outstanding_balance_paise'] as num).toInt();

    return MemberOutstandingBalance(
      flatId: json['flat_id'] as String,
      memberId: json['member_id'] as String,
      ledgerCreditPaise: credit,
      ledgerDebitPaise: debit,
      ledgerBalancePaise: ledgerBal,
      settlementPaidPaise: paid,
      settlementReceivedPaise: received,
      outstandingBalancePaise: outstanding,
    );
  }

  final String flatId;
  final String memberId;
  final int ledgerCreditPaise;
  final int ledgerDebitPaise;
  final int ledgerBalancePaise;
  final int settlementPaidPaise;
  final int settlementReceivedPaise;
  final int outstandingBalancePaise;

  bool get isOwed => outstandingBalancePaise > 0;
  bool get owes => outstandingBalancePaise < 0;
  bool get isSettled => outstandingBalancePaise == 0;
}
