/// Immutable derived balance projection for an active flat member.
///
/// Authoritative values come from PostgreSQL `public.member_balances` VIEW
/// (`balancePaise = creditPaise - debitPaise`).
final class MemberBalance {
  const MemberBalance({
    required this.flatId,
    required this.memberId,
    required this.creditPaise,
    required this.debitPaise,
    required this.balancePaise,
  });

  factory MemberBalance.fromJson(Map<String, dynamic> json) {
    final credit = (json['credit_paise'] as num).toInt();
    final debit = (json['debit_paise'] as num).toInt();
    final balance = json['balance_paise'] == null
        ? credit - debit
        : (json['balance_paise'] as num).toInt();
    return MemberBalance(
      flatId: json['flat_id'] as String,
      memberId: json['member_id'] as String,
      creditPaise: credit,
      debitPaise: debit,
      balancePaise: balance,
    );
  }

  final String flatId;
  final String memberId;
  final int creditPaise;
  final int debitPaise;
  final int balancePaise;

  bool get isOwed => balancePaise > 0;
  bool get owes => balancePaise < 0;
  bool get isSettled => balancePaise == 0;
}
