import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

/// Presence status of a flat member.
enum PresenceStatus {
  active('ACTIVE'),
  away('AWAY'),
  left('LEFT');

  const PresenceStatus(this.dbValue);

  final String dbValue;

  static Result<PresenceStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final status in PresenceStatus.values) {
      if (status.dbValue == normalized) {
        return Success<PresenceStatus>(status);
      }
    }
    return Failure<PresenceStatus>(
      ValidationError(
        userMessage: 'Invalid presence status.',
        developerMessage: 'Unrecognized PresenceStatus: $raw',
      ),
    );
  }
}

/// Validated date range for a member's presence state.
final class PresenceRange {
  const PresenceRange._({
    required this.status,
    required this.startDate,
    this.endDate,
    this.reason,
  });

  final PresenceStatus status;
  final DateTime startDate;
  final DateTime? endDate;
  final String? reason;

  /// Creates a [PresenceRange] after validating that `endDate >= startDate`.
  static Result<PresenceRange> create({
    required PresenceStatus status,
    required DateTime startDate,
    DateTime? endDate,
    String? reason,
  }) {
    final startDay = DateTime.utc(startDate.year, startDate.month, startDate.day);
    final endDay = endDate == null
        ? null
        : DateTime.utc(endDate.year, endDate.month, endDate.day);

    if (endDay != null && endDay.isBefore(startDay)) {
      return const Failure<PresenceRange>(
        ValidationError(
          userMessage: 'End date cannot be earlier than start date.',
          developerMessage: 'PresenceRange endDate < startDate',
        ),
      );
    }

    return Success<PresenceRange>(
      PresenceRange._(
        status: status,
        startDate: startDay,
        endDate: endDay,
        reason: reason?.trim().isEmpty == true ? null : reason?.trim(),
      ),
    );
  }
}

/// Persisted presence entry for a flat member.
final class MemberPresenceRecord {
  const MemberPresenceRecord({
    required this.id,
    required this.flatMemberId,
    required this.status,
    required this.startDate,
    this.endDate,
    this.reason,
    required this.createdAt,
  });

  final String id;
  final String flatMemberId;
  final PresenceStatus status;
  final DateTime startDate;
  final DateTime? endDate;
  final String? reason;
  final DateTime createdAt;
}
