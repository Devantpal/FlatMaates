import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import 'expense_draft_models.dart';

/// Authoritative immutable Official Expense record.
final class Expense {
  const Expense({
    required this.id,
    required this.flatId,
    this.expenseDraftId,
    this.paymentEventId,
    this.billInstanceId,
    required this.createdBy,
    this.payerMemberId,
    required this.amount,
    required this.description,
    required this.category,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String flatId;
  final String? expenseDraftId;
  final String? paymentEventId;
  final String? billInstanceId;
  final String createdBy;
  final String? payerMemberId;
  final Money amount;
  final String description;
  final ExpenseCategory category;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class ExpenseValidators {
  const ExpenseValidators._();

  static Result<void> validateCreate({
    required Money amount,
    required String description,
    required DateTime occurredAt,
    DateTime? now,
  }) {
    if (!amount.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Expense amount must be greater than zero.',
          developerMessage: 'amount must be > 0 paise',
        ),
      );
    }
    final trimmed = description.trim();
    if (trimmed.length < 2 || description.length > 240) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Description must be between 2 and 240 characters.',
          developerMessage: 'Invalid expense description length',
        ),
      );
    }
    final effectiveNow = now ?? DateTime.now().toUtc();
    if (occurredAt.isAfter(effectiveNow.add(const Duration(minutes: 5)))) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Expense date cannot be in the future.',
          developerMessage: 'occurredAt > now + 5m',
        ),
      );
    }
    return const Success<void>(null);
  }
}
