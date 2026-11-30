import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

enum BillInstanceStatus {
  pending('PENDING'),
  paid('PAID'),
  overdue('OVERDUE'),
  waived('WAIVED');

  const BillInstanceStatus(this.dbValue);
  final String dbValue;

  static Result<BillInstanceStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in BillInstanceStatus.values) {
      if (s.dbValue == normalized) return Success<BillInstanceStatus>(s);
    }
    return Failure<BillInstanceStatus>(
      ValidationError(
        userMessage: 'Invalid bill instance status.',
        developerMessage: 'Unrecognized BillInstanceStatus: $raw',
      ),
    );
  }
}

/// Monthly bill occurrence linked to a [RecurringBill].
final class BillInstance {
  const BillInstance({
    required this.id,
    required this.flatId,
    required this.recurringBillId,
    required this.billingMonth,
    required this.expectedAmount,
    this.actualAmount,
    required this.dueDate,
    required this.status,
    this.paidAt,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String flatId;
  final String recurringBillId;
  final DateTime billingMonth;
  final Money expectedAmount;
  final Money? actualAmount;
  final DateTime dueDate;
  final BillInstanceStatus status;
  final DateTime? paidAt;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class BillInstanceValidators {
  const BillInstanceValidators._();

  /// Normalizes any date to the first day of its UTC month (`YYYY-MM-01`).
  static DateTime normalizeBillingMonth(DateTime date) =>
      DateTime.utc(date.year, date.month, 1);

  static Result<void> validateCreate({
    required DateTime billingMonth,
    required Money expectedAmount,
    Money? actualAmount,
    required BillInstanceStatus status,
    DateTime? paidAt,
  }) {
    if (billingMonth.day != 1) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Billing month must be the first day of the month.',
          developerMessage: 'billingMonth.day != 1',
        ),
      );
    }
    if (!expectedAmount.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Expected amount must be greater than zero.',
          developerMessage: 'expectedAmount must be > 0 paise',
        ),
      );
    }
    if (actualAmount != null && !actualAmount.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Actual amount must be greater than zero.',
          developerMessage: 'actualAmount must be > 0 paise',
        ),
      );
    }
    if (status == BillInstanceStatus.paid && paidAt == null) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Paid timestamp is required when status is PAID.',
          developerMessage: 'PAID status requires non-null paidAt',
        ),
      );
    }
    if (status != BillInstanceStatus.paid && paidAt != null) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Paid timestamp is only allowed when status is PAID.',
          developerMessage: 'Non-PAID status cannot have paidAt',
        ),
      );
    }
    return const Success<void>(null);
  }
}
