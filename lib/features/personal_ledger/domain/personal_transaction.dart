import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

enum PersonalTransactionStatus {
  recorded('RECORDED'),
  cancelled('CANCELLED');

  const PersonalTransactionStatus(this.dbValue);
  final String dbValue;

  bool get isRecorded => this == recorded;
  bool get isCancelled => this == cancelled;

  static Result<PersonalTransactionStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in PersonalTransactionStatus.values) {
      if (s.dbValue == normalized) return Success<PersonalTransactionStatus>(s);
    }
    return Failure<PersonalTransactionStatus>(
      ValidationError(
        userMessage: 'Invalid personal transaction status.',
        developerMessage: 'Unrecognized PersonalTransactionStatus: $raw',
      ),
    );
  }
}

/// Immutable personal money transfer between two members of the same flat.
///
/// Intentionally isolated from shared-flat `expenses`, `ledger_entries`, and
/// `settlements`. Direction: [fromMemberId] -> [toMemberId] for [amountPaise].
final class PersonalTransaction {
  const PersonalTransaction({
    required this.id,
    required this.flatId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountPaise,
    this.description,
    required this.status,
    required this.occurredAt,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  }) : assert(amountPaise > 0, 'amountPaise must be strictly positive.');

  final String id;
  final String flatId;
  final String fromMemberId;
  final String toMemberId;
  final int amountPaise;
  final String? description;
  final PersonalTransactionStatus status;
  final DateTime occurredAt;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  Money get amount => Money.fromPaise(amountPaise);

  static Result<PersonalTransaction> fromJson(Map<String, dynamic> json) {
    final statusRes =
        PersonalTransactionStatus.fromDbValue(json['status'] as String);
    if (statusRes.isFailure) {
      return Failure<PersonalTransaction>(statusRes.failureOrNull!);
    }
    final amountPaise = (json['amount_paise'] as num).toInt();
    if (amountPaise <= 0) {
      return const Failure<PersonalTransaction>(
        ValidationError(
          userMessage: 'Transaction amount must be positive.',
          developerMessage: 'amount_paise <= 0 in PersonalTransaction.fromJson',
        ),
      );
    }
    return Success<PersonalTransaction>(
      PersonalTransaction(
        id: json['id'] as String,
        flatId: json['flat_id'] as String,
        fromMemberId: json['from_member_id'] as String,
        toMemberId: json['to_member_id'] as String,
        amountPaise: amountPaise,
        description: json['description'] as String?,
        status: statusRes.valueOrNull!,
        occurredAt: DateTime.parse(json['occurred_at'] as String).toUtc(),
        createdBy: json['created_by'] as String,
        createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
        updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      ),
    );
  }
}

final class PersonalTransactionValidators {
  const PersonalTransactionValidators._();

  static Result<void> validateCreate({
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
    DateTime? nowUtc,
  }) {
    if (fromMemberId.trim().isEmpty || toMemberId.trim().isEmpty) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Both sender and receiver are required.',
          developerMessage: 'Empty fromMemberId or toMemberId',
        ),
      );
    }
    if (fromMemberId == toMemberId) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Sender and receiver must be different members.',
          developerMessage: 'fromMemberId == toMemberId',
        ),
      );
    }
    if (amountPaise <= 0) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Amount must be greater than zero.',
          developerMessage: 'amountPaise <= 0',
        ),
      );
    }
    if (description != null && description.length > 240) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Description cannot exceed 240 characters.',
          developerMessage: 'description.length > 240',
        ),
      );
    }
    if (occurredAt != null) {
      final now = (nowUtc ?? DateTime.now()).toUtc();
      if (occurredAt.toUtc().isAfter(now.add(const Duration(minutes: 5)))) {
        return const Failure<void>(
          ValidationError(
            userMessage: 'Transaction date cannot be in the future.',
            developerMessage: 'occurredAt > now + 5m',
          ),
        );
      }
    }
    return const Success<void>(null);
  }
}
