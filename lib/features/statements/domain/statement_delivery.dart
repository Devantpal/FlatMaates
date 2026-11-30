import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

enum StatementDeliveryChannel {
  share('SHARE'),
  email('EMAIL');

  const StatementDeliveryChannel(this.dbValue);
  final String dbValue;

  bool get isShare => this == share;
  bool get isEmail => this == email;

  static Result<StatementDeliveryChannel> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final c in StatementDeliveryChannel.values) {
      if (c.dbValue == normalized) return Success<StatementDeliveryChannel>(c);
    }
    return Failure<StatementDeliveryChannel>(
      ValidationError(
        userMessage: 'Invalid delivery channel.',
        developerMessage: 'Unrecognized StatementDeliveryChannel: $raw',
      ),
    );
  }
}

enum StatementDeliveryStatus {
  prepared('PREPARED'),
  shared('SHARED'),
  sent('SENT'),
  failed('FAILED');

  const StatementDeliveryStatus(this.dbValue);
  final String dbValue;

  bool get isPrepared => this == prepared;
  bool get isShared => this == shared;
  bool get isSent => this == sent;
  bool get isFailed => this == failed;
  bool get isTerminal => this == sent || this == failed;

  static Result<StatementDeliveryStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in StatementDeliveryStatus.values) {
      if (s.dbValue == normalized) return Success<StatementDeliveryStatus>(s);
    }
    return Failure<StatementDeliveryStatus>(
      ValidationError(
        userMessage: 'Invalid delivery status.',
        developerMessage: 'Unrecognized StatementDeliveryStatus: $raw',
      ),
    );
  }
}

/// Immutable auditable record of a finalized statement delivery attempt.
///
/// Operational metadata only — never alters financial records or statement totals.
final class StatementDelivery {
  const StatementDelivery({
    required this.id,
    required this.statementId,
    required this.flatId,
    required this.memberId,
    required this.channel,
    required this.status,
    this.recipient,
    this.subject,
    this.externalReference,
    this.failureCode,
    this.failureMessage,
    required this.attemptedAt,
    this.deliveredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String statementId;
  final String flatId;
  final String memberId;
  final StatementDeliveryChannel channel;
  final StatementDeliveryStatus status;
  final String? recipient;
  final String? subject;
  final String? externalReference;
  final String? failureCode;
  final String? failureMessage;
  final DateTime attemptedAt;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayRecipient => channel.isShare
      ? 'System Share Sheet'
      : (recipient ?? 'Recipient unavailable');

  static Result<StatementDelivery> fromJson(Map<String, dynamic> json) {
    final channelRes =
        StatementDeliveryChannel.fromDbValue(json['channel'] as String);
    if (channelRes.isFailure) {
      return Failure<StatementDelivery>(channelRes.failureOrNull!);
    }
    final statusRes =
        StatementDeliveryStatus.fromDbValue(json['status'] as String);
    if (statusRes.isFailure) {
      return Failure<StatementDelivery>(statusRes.failureOrNull!);
    }
    return Success<StatementDelivery>(
      StatementDelivery(
        id: json['id'] as String,
        statementId: json['statement_id'] as String,
        flatId: json['flat_id'] as String,
        memberId: json['member_id'] as String,
        channel: channelRes.valueOrNull!,
        status: statusRes.valueOrNull!,
        recipient: json['recipient'] as String?,
        subject: json['subject'] as String?,
        externalReference: json['external_reference'] as String?,
        failureCode: json['failure_code'] as String?,
        failureMessage: json['failure_message'] as String?,
        attemptedAt: DateTime.parse(json['attempted_at'] as String).toUtc(),
        deliveredAt: json['delivered_at'] == null
            ? null
            : DateTime.parse(json['delivered_at'] as String).toUtc(),
        createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
        updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      ),
    );
  }
}

final class StatementDeliveryValidators {
  const StatementDeliveryValidators._();

  static Result<void> validateTransition({
    required StatementDeliveryChannel channel,
    required StatementDeliveryStatus from,
    required StatementDeliveryStatus to,
  }) {
    if (from == StatementDeliveryStatus.sent ||
        from == StatementDeliveryStatus.failed) {
      return Failure<void>(
        ValidationError(
          userMessage: 'Completed or failed delivery records are immutable.',
          developerMessage: 'Terminal status $from cannot transition to $to',
        ),
      );
    }
    if (from == StatementDeliveryStatus.shared &&
        to != StatementDeliveryStatus.failed) {
      return Failure<void>(
        ValidationError(
          userMessage: 'Invalid delivery status transition.',
          developerMessage: 'SHARED can only transition to FAILED, not $to',
        ),
      );
    }
    if (to == StatementDeliveryStatus.shared &&
        channel != StatementDeliveryChannel.share) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Only SHARE deliveries can be marked SHARED.',
          developerMessage: 'Invalid channel for SHARED',
        ),
      );
    }
    if (to == StatementDeliveryStatus.sent &&
        channel != StatementDeliveryChannel.email) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Only EMAIL deliveries can be marked SENT.',
          developerMessage: 'Invalid channel for SENT',
        ),
      );
    }
    if (to == StatementDeliveryStatus.prepared) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Cannot transition back to PREPARED.',
          developerMessage: 'Invalid transition to PREPARED',
        ),
      );
    }
    return const Success<void>(null);
  }
}
