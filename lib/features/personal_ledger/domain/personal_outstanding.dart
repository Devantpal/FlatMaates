import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

/// Read-only derived personal outstanding balance between two active members
/// of the same flat, sourced from `public.personal_outstanding_balances`.
///
/// Distinction from `PersonalBalance` (`public.personal_balances`):
/// - `personal_balances` is transaction-only (aggregates `personal_transactions`
///   only and does NOT subtract `personal_repayments`).
/// - `personal_outstanding_balances` is repayment-adjusted (aggregates both
///   `personal_transactions` and `personal_repayments`) and returns only
///   strictly positive net obligations.
///
/// Mandatory direction semantics:
/// - [debtorMemberId]: the member who owes money
/// - [creditorMemberId]: the member who should receive money
/// - [outstandingPaise]: strictly positive integer paise owed
final class PersonalOutstanding {
  const PersonalOutstanding({
    required this.flatId,
    required this.debtorMemberId,
    required this.creditorMemberId,
    required this.outstandingPaise,
  }) : assert(
          outstandingPaise > 0,
          'outstandingPaise must be strictly positive.',
        );

  final String flatId;
  final String debtorMemberId;
  final String creditorMemberId;
  final int outstandingPaise;

  Money get outstanding => Money.fromPaise(outstandingPaise);

  static Result<PersonalOutstanding> fromJson(Map<String, dynamic> json) {
    final rawAmount = json['outstanding_paise'];
    if (rawAmount is! num) {
      return const Failure<PersonalOutstanding>(
        ValidationError(
          userMessage: 'Invalid outstanding balance.',
          developerMessage: 'Missing or non-numeric outstanding_paise',
        ),
      );
    }
    final paise = rawAmount.toInt();
    if (paise <= 0) {
      return const Failure<PersonalOutstanding>(
        ValidationError(
          userMessage: 'Outstanding balance must be positive.',
          developerMessage:
              'outstanding_paise <= 0 in PersonalOutstanding.fromJson',
        ),
      );
    }
    return Success<PersonalOutstanding>(
      PersonalOutstanding(
        flatId: json['flat_id'] as String,
        debtorMemberId: json['debtor_member_id'] as String,
        creditorMemberId: json['creditor_member_id'] as String,
        outstandingPaise: paise,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'flat_id': flatId,
        'debtor_member_id': debtorMemberId,
        'creditor_member_id': creditorMemberId,
        'outstanding_paise': outstandingPaise,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonalOutstanding &&
          other.flatId == flatId &&
          other.debtorMemberId == debtorMemberId &&
          other.creditorMemberId == creditorMemberId &&
          other.outstandingPaise == outstandingPaise);

  @override
  int get hashCode => Object.hash(
        flatId,
        debtorMemberId,
        creditorMemberId,
        outstandingPaise,
      );
}
