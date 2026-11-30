import '../../../core/utils/money.dart';

/// Read-only advisory transfer suggestion produced by [DebtSimplificationService].
///
/// Represents a proposed repayment from [fromMemberId] (debtor) to
/// [toMemberId] (creditor) for [amountPaise] (strictly positive integer paise).
/// This is never persisted as a database record or automatically executed.
class SettlementSuggestion {
  const SettlementSuggestion({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountPaise,
  }) : assert(amountPaise > 0, 'Suggestion amountPaise must be positive.');

  final String fromMemberId;
  final String toMemberId;
  final int amountPaise;

  Money get amount => Money.fromPaise(amountPaise);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SettlementSuggestion &&
        other.fromMemberId == fromMemberId &&
        other.toMemberId == toMemberId &&
        other.amountPaise == amountPaise;
  }

  @override
  int get hashCode => Object.hash(fromMemberId, toMemberId, amountPaise);

  @override
  String toString() =>
      'SettlementSuggestion(from: $fromMemberId, to: $toMemberId, amountPaise: $amountPaise)';
}
