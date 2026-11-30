import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

enum NotificationEventType {
  expenseCreated('EXPENSE_CREATED'),
  expenseApprovalRequired('EXPENSE_APPROVAL_REQUIRED'),
  expenseApproved('EXPENSE_APPROVED'),
  expenseRejected('EXPENSE_REJECTED'),
  settlementCreated('SETTLEMENT_CREATED'),
  settlementUpdated('SETTLEMENT_UPDATED'),
  settlementCompleted('SETTLEMENT_COMPLETED'),
  personalTransactionCreated('PERSONAL_TRANSACTION_CREATED'),
  personalRepaymentCreated('PERSONAL_REPAYMENT_CREATED'),
  personalRepaymentCancelled('PERSONAL_REPAYMENT_CANCELLED'),
  personalOutstandingChanged('PERSONAL_OUTSTANDING_CHANGED'),
  statementGenerated('STATEMENT_GENERATED'),
  statementFinalized('STATEMENT_FINALIZED'),
  statementReadyToShare('STATEMENT_READY_TO_SHARE'),
  statementEmailSent('STATEMENT_EMAIL_SENT'),
  statementEmailFailed('STATEMENT_EMAIL_FAILED'),
  billDueReminder('BILL_DUE_REMINDER'),
  billOverdueReminder('BILL_OVERDUE_REMINDER'),
  settlementReminder('SETTLEMENT_REMINDER'),
  personalRepaymentReminder('PERSONAL_REPAYMENT_REMINDER'),
  monthlyStatementReady('MONTHLY_STATEMENT_READY');

  const NotificationEventType(this.dbValue);
  final String dbValue;

  static Result<NotificationEventType> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final e in NotificationEventType.values) {
      if (e.dbValue == normalized) return Success<NotificationEventType>(e);
    }
    return Failure<NotificationEventType>(
      ValidationError(
        userMessage: 'Unsupported notification type.',
        developerMessage: 'Unrecognized NotificationEventType: $raw',
      ),
    );
  }
}

enum NotificationStatus {
  unread('UNREAD'),
  read('READ');

  const NotificationStatus(this.dbValue);
  final String dbValue;

  bool get isUnread => this == unread;
  bool get isRead => this == read;

  static Result<NotificationStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in NotificationStatus.values) {
      if (s.dbValue == normalized) return Success<NotificationStatus>(s);
    }
    return Failure<NotificationStatus>(
      ValidationError(
        userMessage: 'Invalid notification status.',
        developerMessage: 'Unrecognized NotificationStatus: $raw',
      ),
    );
  }
}

/// Informational user-scoped notification derived from an authoritative backend event.
final class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    this.flatId,
    required this.eventType,
    required this.title,
    required this.body,
    required this.entityType,
    required this.entityId,
    required this.status,
    this.readAt,
    required this.dedupKey,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String? flatId;
  final NotificationEventType eventType;
  final String title;
  final String body;
  final String entityType;
  final String entityId;
  final NotificationStatus status;
  final DateTime? readAt;
  final String dedupKey;
  final DateTime createdAt;

  bool get isUnread => status.isUnread;
  bool get isRead => status.isRead;

  static Result<AppNotification> fromJson(Map<String, dynamic> json) {
    final eventRes =
        NotificationEventType.fromDbValue(json['event_type'] as String);
    if (eventRes.isFailure) return Failure(eventRes.failureOrNull!);

    final statusRes = NotificationStatus.fromDbValue(json['status'] as String);
    if (statusRes.isFailure) return Failure(statusRes.failureOrNull!);

    final createdAt = DateTime.tryParse(json['created_at'] as String? ?? '')
        ?.toUtc();
    if (createdAt == null) {
      return const Failure<AppNotification>(
        ValidationError(
          userMessage: 'Invalid notification timestamp.',
          developerMessage: 'Missing or invalid created_at in AppNotification',
        ),
      );
    }

    final rawReadAt = json['read_at'] as String?;
    final readAt =
        rawReadAt == null ? null : DateTime.tryParse(rawReadAt)?.toUtc();

    return Success<AppNotification>(
      AppNotification(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        flatId: json['flat_id'] as String?,
        eventType: eventRes.valueOrNull!,
        title: json['title'] as String,
        body: json['body'] as String,
        entityType: json['entity_type'] as String,
        entityId: json['entity_id'] as String,
        status: statusRes.valueOrNull!,
        readAt: readAt,
        dedupKey: json['dedup_key'] as String,
        createdAt: createdAt,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppNotification &&
          other.id == id &&
          other.userId == userId &&
          other.status == status &&
          other.dedupKey == dedupKey);

  @override
  int get hashCode => Object.hash(id, userId, status, dedupKey);
}

final class NotificationPreferences {
  const NotificationPreferences({
    this.expenseNotifications = true,
    this.settlementNotifications = true,
    this.personalTransactionNotifications = true,
    this.personalRepaymentNotifications = true,
    this.statementNotifications = true,
  });

  final bool expenseNotifications;
  final bool settlementNotifications;
  final bool personalTransactionNotifications;
  final bool personalRepaymentNotifications;
  final bool statementNotifications;

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      expenseNotifications: (json['expense_notifications'] as bool?) ?? true,
      settlementNotifications:
          (json['settlement_notifications'] as bool?) ?? true,
      personalTransactionNotifications:
          (json['personal_transaction_notifications'] as bool?) ?? true,
      personalRepaymentNotifications:
          (json['personal_repayment_notifications'] as bool?) ?? true,
      statementNotifications:
          (json['statement_notifications'] as bool?) ?? true,
    );
  }
}

/// Resolves safe in-app deep links for notifications without bypassing RLS/auth.
final class NotificationDeepLinkResolver {
  const NotificationDeepLinkResolver._();

  static String? resolve(AppNotification n) {
    final flatId = n.flatId;
    if (flatId == null || flatId.trim().isEmpty) return null;

    return switch (n.eventType) {
      NotificationEventType.expenseCreated ||
      NotificationEventType.expenseApprovalRequired ||
      NotificationEventType.expenseApproved ||
      NotificationEventType.expenseRejected ||
      NotificationEventType.billDueReminder ||
      NotificationEventType.billOverdueReminder =>
        '/flats/$flatId',
      NotificationEventType.settlementCreated ||
      NotificationEventType.settlementUpdated ||
      NotificationEventType.settlementCompleted ||
      NotificationEventType.settlementReminder =>
        '/flats/$flatId/settlements',
      NotificationEventType.personalTransactionCreated ||
      NotificationEventType.personalRepaymentCreated ||
      NotificationEventType.personalRepaymentCancelled ||
      NotificationEventType.personalOutstandingChanged ||
      NotificationEventType.personalRepaymentReminder =>
        '/flats/$flatId/personal-ledger',
      NotificationEventType.statementGenerated ||
      NotificationEventType.statementFinalized ||
      NotificationEventType.statementReadyToShare ||
      NotificationEventType.statementEmailSent ||
      NotificationEventType.statementEmailFailed ||
      NotificationEventType.monthlyStatementReady =>
        '/flats/$flatId/statements',
    };
  }
}
