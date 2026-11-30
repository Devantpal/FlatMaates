import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

enum ExpenseCategory {
  rent('RENT'),
  electricity('ELECTRICITY'),
  wifi('WIFI'),
  water('WATER'),
  gas('GAS'),
  groceries('GROCERIES'),
  food('FOOD'),
  transport('TRANSPORT'),
  household('HOUSEHOLD'),
  other('OTHER');

  const ExpenseCategory(this.dbValue);
  final String dbValue;

  static Result<ExpenseCategory> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final c in ExpenseCategory.values) {
      if (c.dbValue == normalized) return Success<ExpenseCategory>(c);
    }
    return Failure<ExpenseCategory>(
      ValidationError(
        userMessage: 'Invalid expense category.',
        developerMessage: 'Unrecognized ExpenseCategory: $raw',
      ),
    );
  }
}

enum ExpenseDraftSource {
  manual('MANUAL'),
  paymentEvent('PAYMENT_EVENT'),
  billInstance('BILL_INSTANCE'),
  other('OTHER');

  const ExpenseDraftSource(this.dbValue);
  final String dbValue;

  static Result<ExpenseDraftSource> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in ExpenseDraftSource.values) {
      if (s.dbValue == normalized) return Success<ExpenseDraftSource>(s);
    }
    return Failure<ExpenseDraftSource>(
      ValidationError(
        userMessage: 'Invalid expense draft source.',
        developerMessage: 'Unrecognized ExpenseDraftSource: $raw',
      ),
    );
  }
}

enum ExpenseDraftStatus {
  draft('DRAFT'),
  reviewRequired('REVIEW_REQUIRED'),
  edited('EDITED'),
  approved('APPROVED'),
  rejected('REJECTED'),
  duplicate('DUPLICATE');

  const ExpenseDraftStatus(this.dbValue);
  final String dbValue;

  bool get isEditableByCreator =>
      this == draft || this == reviewRequired || this == edited;

  bool get isTerminal => this == rejected || this == duplicate;

  static Result<ExpenseDraftStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in ExpenseDraftStatus.values) {
      if (s.dbValue == normalized) return Success<ExpenseDraftStatus>(s);
    }
    return Failure<ExpenseDraftStatus>(
      ValidationError(
        userMessage: 'Invalid expense draft status.',
        developerMessage: 'Unrecognized ExpenseDraftStatus: $raw',
      ),
    );
  }
}

/// Pre-approval expense draft (NOT an official ledger expense).
final class ExpenseDraft {
  const ExpenseDraft({
    required this.id,
    required this.flatId,
    this.paymentEventId,
    this.billInstanceId,
    required this.createdBy,
    this.payerMemberId,
    required this.amount,
    required this.description,
    required this.category,
    required this.draftSource,
    required this.status,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String flatId;
  final String? paymentEventId;
  final String? billInstanceId;
  final String createdBy;
  final String? payerMemberId;
  final Money amount;
  final String description;
  final ExpenseCategory category;
  final ExpenseDraftSource draftSource;
  final ExpenseDraftStatus status;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class ExpenseDraftValidators {
  const ExpenseDraftValidators._();

  static Result<void> validateCreate({
    required Money amount,
    required String description,
    required ExpenseDraftSource draftSource,
    required DateTime occurredAt,
    String? paymentEventId,
    String? billInstanceId,
    DateTime? now,
  }) {
    if (!amount.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Amount must be greater than zero.',
          developerMessage: 'amount must be > 0 paise',
        ),
      );
    }
    final trimmed = description.trim();
    if (trimmed.length < 2 || description.length > 240) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Description must be between 2 and 240 characters.',
          developerMessage: 'Invalid expense draft description length',
        ),
      );
    }
    final effectiveNow = now ?? DateTime.now().toUtc();
    if (occurredAt.isAfter(effectiveNow.add(const Duration(minutes: 5)))) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Occurred date cannot be in the future.',
          developerMessage: 'occurredAt > now + 5m',
        ),
      );
    }
    if (draftSource == ExpenseDraftSource.paymentEvent &&
        paymentEventId == null) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'A payment event is required for PAYMENT_EVENT drafts.',
          developerMessage: 'PAYMENT_EVENT source requires paymentEventId',
        ),
      );
    }
    if (draftSource == ExpenseDraftSource.billInstance &&
        billInstanceId == null) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'A bill instance is required for BILL_INSTANCE drafts.',
          developerMessage: 'BILL_INSTANCE source requires billInstanceId',
        ),
      );
    }
    return const Success<void>(null);
  }

  static Result<void> validateTransition({
    required ExpenseDraftStatus from,
    required ExpenseDraftStatus to,
  }) {
    if (from.isTerminal && from != to) {
      return Failure<void>(
        BusinessRuleError(
          userMessage: 'Cannot change status from ${from.dbValue}.',
          developerMessage: 'Terminal status ${from.dbValue} -> ${to.dbValue}',
        ),
      );
    }
    if (from == ExpenseDraftStatus.approved &&
        (to == ExpenseDraftStatus.draft ||
            to == ExpenseDraftStatus.reviewRequired)) {
      return Failure<void>(
        BusinessRuleError(
          userMessage: 'An approved draft cannot revert to ${to.dbValue}.',
          developerMessage: 'APPROVED -> ${to.dbValue} disallowed',
        ),
      );
    }
    return const Success<void>(null);
  }
}
