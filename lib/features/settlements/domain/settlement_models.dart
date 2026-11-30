import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../payments/domain/payment_event_models.dart';

enum SettlementStatus {
  pending('PENDING'),
  completed('COMPLETED'),
  cancelled('CANCELLED');

  const SettlementStatus(this.dbValue);
  final String dbValue;

  bool get isTerminal => this == completed || this == cancelled;

  static Result<SettlementStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in SettlementStatus.values) {
      if (s.dbValue == normalized) return Success<SettlementStatus>(s);
    }
    return Failure<SettlementStatus>(
      ValidationError(
        userMessage: 'Invalid settlement status.',
        developerMessage: 'Unrecognized SettlementStatus: $raw',
      ),
    );
  }
}

/// Immutable settlement repayment record between two members of a flat.
final class Settlement {
  const Settlement({
    required this.id,
    required this.flatId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    this.reference,
    this.note,
    required this.initiatedAt,
    this.confirmedAt,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String flatId;
  final String fromMemberId;
  final String toMemberId;
  final Money amount;
  final SettlementStatus status;
  final PaymentMethod paymentMethod;
  final String? reference;
  final String? note;
  final DateTime initiatedAt;
  final DateTime? confirmedAt;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class SettlementValidators {
  const SettlementValidators._();

  static Result<void> validateCreate({
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
    String? reference,
    String? note,
  }) {
    if (fromMemberId.trim().isEmpty || toMemberId.trim().isEmpty) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Sender and recipient are required.',
          developerMessage: 'Empty member id in settlement',
        ),
      );
    }
    if (fromMemberId == toMemberId) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Sender and recipient must be different members.',
          developerMessage: 'fromMemberId == toMemberId',
        ),
      );
    }
    if (!amount.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Settlement amount must be greater than zero.',
          developerMessage: 'amount <= 0 paise',
        ),
      );
    }
    if (reference != null && reference.length > 128) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Reference must be 128 characters or less.',
          developerMessage: 'reference > 128 chars',
        ),
      );
    }
    if (note != null && note.length > 240) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Note must be 240 characters or less.',
          developerMessage: 'note > 240 chars',
        ),
      );
    }
    return const Success<void>(null);
  }
}
