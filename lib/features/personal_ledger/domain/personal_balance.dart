import '../../../core/utils/money.dart';

/// Read-only derived personal balance for an active flat member.
///
/// Sourced exclusively from `public.personal_balances` VIEW:
/// `balance_paise = money_received_paise - money_given_paise`.
/// Positive = owed money; negative = owes money; zero = settled.
final class PersonalBalance {
  const PersonalBalance({
    required this.flatId,
    required this.memberId,
    required this.moneyGivenPaise,
    required this.moneyReceivedPaise,
    required this.balancePaise,
  });

  final String flatId;
  final String memberId;
  final int moneyGivenPaise;
  final int moneyReceivedPaise;
  final int balancePaise;

  Money get moneyGiven => Money.fromPaise(moneyGivenPaise);
  Money get moneyReceived => Money.fromPaise(moneyReceivedPaise);
  Money get balance => Money.fromPaise(balancePaise);

  bool get isOwed => balancePaise > 0;
  bool get owes => balancePaise < 0;
  bool get isSettled => balancePaise == 0;

  factory PersonalBalance.fromJson(Map<String, dynamic> json) {
    return PersonalBalance(
      flatId: json['flat_id'] as String,
      memberId: json['member_id'] as String,
      moneyGivenPaise: (json['money_given_paise'] as num).toInt(),
      moneyReceivedPaise: (json['money_received_paise'] as num).toInt(),
      balancePaise: (json['balance_paise'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'flat_id': flatId,
        'member_id': memberId,
        'money_given_paise': moneyGivenPaise,
        'money_received_paise': moneyReceivedPaise,
        'balance_paise': balancePaise,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonalBalance &&
          other.flatId == flatId &&
          other.memberId == memberId &&
          other.moneyGivenPaise == moneyGivenPaise &&
          other.moneyReceivedPaise == moneyReceivedPaise &&
          other.balancePaise == balancePaise);

  @override
  int get hashCode => Object.hash(
        flatId,
        memberId,
        moneyGivenPaise,
        moneyReceivedPaise,
        balancePaise,
      );
}
