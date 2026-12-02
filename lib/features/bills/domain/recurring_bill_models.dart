import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

enum BillCategory {
  rent('RENT'),
  electricity('ELECTRICITY'),
  wifi('WIFI'),
  water('WATER'),
  gas('GAS'),
  other('OTHER');

  const BillCategory(this.dbValue);
  final String dbValue;

  static Result<BillCategory> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final c in BillCategory.values) {
      if (c.dbValue == normalized) return Success<BillCategory>(c);
    }
    return Failure<BillCategory>(
      ValidationError(
        userMessage: 'Invalid bill category.',
        developerMessage: 'Unrecognized BillCategory: $raw',
      ),
    );
  }
}

enum BillFrequency {
  monthly('MONTHLY');

  const BillFrequency(this.dbValue);
  final String dbValue;

  static Result<BillFrequency> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final f in BillFrequency.values) {
      if (f.dbValue == normalized) return Success<BillFrequency>(f);
    }
    return Failure<BillFrequency>(
      ValidationError(
        userMessage: 'Invalid bill frequency.',
        developerMessage: 'Unrecognized BillFrequency: $raw',
      ),
    );
  }
}

/// Recurring household bill configuration (separate from monthly bill instances).
final class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.flatId,
    required this.name,
    required this.category,
    required this.expectedAmount,
    required this.frequency,
    required this.dueDay,
    this.reminderDaysBefore = 3,
    required this.active,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String flatId;
  final String name;
  final BillCategory category;
  final Money expectedAmount;
  final BillFrequency frequency;
  final int dueDay;
  final int reminderDaysBefore;
  final bool active;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class RecurringBillValidators {
  const RecurringBillValidators._();

  static Result<void> validateInput({
    required String name,
    required Money expectedAmount,
    required int dueDay,
  }) {
    final trimmed = name.trim();
    if (trimmed.length < 2 || trimmed.length > 100) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Bill name must be between 2 and 100 characters.',
          developerMessage: 'Invalid recurring bill name length',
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
    if (dueDay < 1 || dueDay > 31) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Due day must be between 1 and 31.',
          developerMessage: 'dueDay out of 1..31 range',
        ),
      );
    }
    return const Success<void>(null);
  }
}
