import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

enum PersonalRepaymentStatus {
  recorded('RECORDED'),
  cancelled('CANCELLED');

  const PersonalRepaymentStatus(this.dbValue);
  final String dbValue;

  bool get isRecorded => this == recorded;
  bool get isCancelled => this == cancelled;

  static Result<PersonalRepaymentStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in PersonalRepaymentStatus.values) {
      if (s.dbValue == normalized) return Success<PersonalRepaymentStatus>(s);
    }
    return Failure<PersonalRepaymentStatus>(
      ValidationError(
        userMessage: 'Invalid personal repayment status.',
        developerMessage: 'Unrecognized PersonalRepaymentStatus: $raw',
      ),
    );
  }
}

/// Immutable personal repayment record between two active members of a flat.
///
/// Direction: [fromMemberId] (payer) repays [toMemberId] (receiver) for
/// [amountPaise]. Isolated from shared-flat `settlements` and `ledger_entries`.
final class PersonalRepayment {
  const PersonalRepayment({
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
  final PersonalRepaymentStatus status;
  final DateTime occurredAt;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  Money get amount => Money.fromPaise(amountPaise);

  static Result<PersonalRepayment> fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];
    if (rawStatus is! String) {
      return const Failure<PersonalRepayment>(
        ValidationError(
          userMessage: 'Invalid personal repayment status.',
          developerMessage: 'Missing or non-string status in PersonalRepayment',
        ),
      );
    }
    final statusRes = PersonalRepaymentStatus.fromDbValue(rawStatus);
    if (statusRes.isFailure) {
      return Failure<PersonalRepayment>(statusRes.failureOrNull!);
    }

    final rawAmount = json['amount_paise'];
    if (rawAmount is! num) {
      return const Failure<PersonalRepayment>(
        ValidationError(
          userMessage: 'Invalid repayment amount.',
          developerMessage: 'Missing or non-numeric amount_paise',
        ),
      );
    }
    final amountPaise = rawAmount.toInt();
    if (amountPaise <= 0) {
      return const Failure<PersonalRepayment>(
        ValidationError(
          userMessage: 'Repayment amount must be positive.',
          developerMessage: 'amount_paise <= 0 in PersonalRepayment.fromJson',
        ),
      );
    }

    final occurredAt = _parseUtcTimestamp(json['occurred_at']);
    final createdAt = _parseUtcTimestamp(json['created_at']);
    final updatedAt = _parseUtcTimestamp(json['updated_at']);
    if (occurredAt == null || createdAt == null || updatedAt == null) {
      return const Failure<PersonalRepayment>(
        ValidationError(
          userMessage: 'Invalid repayment timestamp.',
          developerMessage: 'Failed to parse timestamp in PersonalRepayment.fromJson',
        ),
      );
    }

    return Success<PersonalRepayment>(
      PersonalRepayment(
        id: json['id'] as String,
        flatId: json['flat_id'] as String,
        fromMemberId: json['from_member_id'] as String,
        toMemberId: json['to_member_id'] as String,
        amountPaise: amountPaise,
        description: json['description'] as String?,
        status: statusRes.valueOrNull!,
        occurredAt: occurredAt,
        createdBy: json['created_by'] as String,
        createdAt: createdAt,
        updatedAt: updatedAt,
      ),
    );
  }

  static DateTime? _parseUtcTimestamp(Object? raw) {
    if (raw is DateTime) return raw.toUtc();
    if (raw is! String || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonalRepayment &&
          other.id == id &&
          other.flatId == flatId &&
          other.fromMemberId == fromMemberId &&
          other.toMemberId == toMemberId &&
          other.amountPaise == amountPaise &&
          other.description == description &&
          other.status == status &&
          other.occurredAt == occurredAt &&
          other.createdBy == createdBy &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt);

  @override
  int get hashCode => Object.hash(
        id,
        flatId,
        fromMemberId,
        toMemberId,
        amountPaise,
        description,
        status,
        occurredAt,
        createdBy,
        createdAt,
        updatedAt,
      );
}

final class PersonalRepaymentValidators {
  const PersonalRepaymentValidators._();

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
          userMessage: 'Both payer and receiver are required.',
          developerMessage: 'Empty fromMemberId or toMemberId',
        ),
      );
    }
    if (fromMemberId == toMemberId) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'You cannot record a repayment to yourself.',
          developerMessage: 'fromMemberId == toMemberId',
        ),
      );
    }
    if (amountPaise <= 0) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Repayment amount must be greater than zero.',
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
            userMessage: 'Repayment date cannot be in the future.',
            developerMessage: 'occurredAt > now + 5m',
          ),
        );
      }
    }
    return const Success<void>(null);
  }
}
