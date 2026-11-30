import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

enum PaymentMethod {
  upi('UPI'),
  bankTransfer('BANK_TRANSFER'),
  cash('CASH'),
  card('CARD'),
  other('OTHER');

  const PaymentMethod(this.dbValue);
  final String dbValue;

  static Result<PaymentMethod> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final m in PaymentMethod.values) {
      if (m.dbValue == normalized) return Success<PaymentMethod>(m);
    }
    return Failure<PaymentMethod>(
      ValidationError(
        userMessage: 'Invalid payment method.',
        developerMessage: 'Unrecognized PaymentMethod: $raw',
      ),
    );
  }
}

enum PaymentSource {
  manual('MANUAL'),
  androidNotification('ANDROID_NOTIFICATION'),
  sms('SMS'),
  importSource('IMPORT'),
  other('OTHER');

  const PaymentSource(this.dbValue);
  final String dbValue;

  static Result<PaymentSource> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in PaymentSource.values) {
      if (s.dbValue == normalized) return Success<PaymentSource>(s);
    }
    return Failure<PaymentSource>(
      ValidationError(
        userMessage: 'Invalid payment source.',
        developerMessage: 'Unrecognized PaymentSource: $raw',
      ),
    );
  }
}

enum PaymentEventStatus {
  detected('DETECTED'),
  reviewRequired('REVIEW_REQUIRED'),
  linked('LINKED'),
  rejected('REJECTED'),
  duplicate('DUPLICATE');

  const PaymentEventStatus(this.dbValue);
  final String dbValue;

  bool get isTerminal => this == rejected || this == duplicate;

  static Result<PaymentEventStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in PaymentEventStatus.values) {
      if (s.dbValue == normalized) return Success<PaymentEventStatus>(s);
    }
    return Failure<PaymentEventStatus>(
      ValidationError(
        userMessage: 'Invalid payment event status.',
        developerMessage: 'Unrecognized PaymentEventStatus: $raw',
      ),
    );
  }
}

/// Normalized payment event (intermediate event between Bill Instances and Expense Drafts).
///
/// Never stores raw SMS or Android notification text.
final class PaymentEvent {
  const PaymentEvent({
    required this.id,
    required this.flatId,
    this.billInstanceId,
    required this.amount,
    required this.occurredAt,
    required this.detectedAt,
    required this.paymentMethod,
    required this.source,
    this.reference,
    this.referenceHash,
    required this.status,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String flatId;
  final String? billInstanceId;
  final Money amount;
  final DateTime occurredAt;
  final DateTime detectedAt;
  final PaymentMethod paymentMethod;
  final PaymentSource source;
  final String? reference;
  final String? referenceHash;
  final PaymentEventStatus status;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class PaymentEventValidators {
  const PaymentEventValidators._();

  static Result<void> validateCreate({
    required Money amount,
    required DateTime occurredAt,
    DateTime? detectedAt,
    String? reference,
    String? referenceHash,
    required PaymentEventStatus status,
    String? billInstanceId,
  }) {
    if (!amount.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Payment amount must be greater than zero.',
          developerMessage: 'amount must be > 0 paise',
        ),
      );
    }
    final effectiveDetected = detectedAt ?? DateTime.now().toUtc();
    if (occurredAt.isAfter(effectiveDetected.add(const Duration(minutes: 5)))) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Payment occurred timestamp cannot be in the future.',
          developerMessage: 'occurredAt > detectedAt + 5m',
        ),
      );
    }
    if (reference != null) {
      final trimmed = reference.trim();
      if (trimmed.isEmpty || reference.length > 128) {
        return const Failure<void>(
          ValidationError(
            userMessage: 'Reference must be between 1 and 128 characters.',
            developerMessage: 'Invalid payment reference length',
          ),
        );
      }
    }
    if (referenceHash != null &&
        (referenceHash.length < 16 || referenceHash.length > 128)) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Invalid reference hash.',
          developerMessage: 'referenceHash length must be 16..128',
        ),
      );
    }
    if (status == PaymentEventStatus.linked && billInstanceId == null) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Linking requires a valid bill instance.',
          developerMessage: 'LINKED status requires billInstanceId',
        ),
      );
    }
    return const Success<void>(null);
  }

  static Result<void> validateTransition({
    required PaymentEventStatus from,
    required PaymentEventStatus to,
    String? billInstanceId,
  }) {
    if (from.isTerminal && from != to) {
      return Failure<void>(
        BusinessRuleError(
          userMessage: 'Cannot change status from ${from.dbValue}.',
          developerMessage: 'Terminal status ${from.dbValue} -> ${to.dbValue}',
        ),
      );
    }
    if (from == PaymentEventStatus.linked && to == PaymentEventStatus.detected) {
      return const Failure<void>(
        BusinessRuleError(
          userMessage: 'A linked payment cannot revert to DETECTED.',
          developerMessage: 'LINKED -> DETECTED disallowed',
        ),
      );
    }
    if (to == PaymentEventStatus.linked && billInstanceId == null) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'A bill instance is required to link this payment.',
          developerMessage: 'LINKED transition missing billInstanceId',
        ),
      );
    }
    return const Success<void>(null);
  }
}
