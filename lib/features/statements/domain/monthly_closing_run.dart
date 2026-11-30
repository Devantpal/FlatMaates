import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import 'monthly_statement_models.dart';

enum MonthlyClosingStatus {
  finalized('FINALIZED'),
  failed('FAILED');

  const MonthlyClosingStatus(this.dbValue);
  final String dbValue;

  bool get isFinalized => this == finalized;
  bool get isFailed => this == failed;

  static Result<MonthlyClosingStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in MonthlyClosingStatus.values) {
      if (s.dbValue == normalized) return Success<MonthlyClosingStatus>(s);
    }
    return Failure<MonthlyClosingStatus>(
      ValidationError(
        userMessage: 'Invalid closing status.',
        developerMessage: 'Unrecognized MonthlyClosingStatus: $raw',
      ),
    );
  }
}

/// Server-recorded closing run metadata for an eligible flat billing month.
final class MonthlyClosingRun {
  const MonthlyClosingRun({
    required this.id,
    required this.flatId,
    required this.billingMonth,
    required this.periodStartAt,
    required this.periodEndAt,
    this.statementId,
    required this.status,
    required this.executionContext,
    required this.attemptCount,
    this.failureReason,
    required this.completedAt,
  });

  final String id;
  final String flatId;
  final BillingMonth billingMonth;
  final DateTime periodStartAt;
  final DateTime periodEndAt;
  final String? statementId;
  final MonthlyClosingStatus status;
  final String executionContext;
  final int attemptCount;
  final String? failureReason;
  final DateTime completedAt;

  static Result<MonthlyClosingRun> fromJson(Map<String, dynamic> json) {
    final monthRes = BillingMonth.parse(json['billing_month'] as String);
    if (monthRes.isFailure) {
      return Failure<MonthlyClosingRun>(monthRes.failureOrNull!);
    }
    final statusRes = MonthlyClosingStatus.fromDbValue(json['status'] as String);
    if (statusRes.isFailure) {
      return Failure<MonthlyClosingRun>(statusRes.failureOrNull!);
    }
    return Success<MonthlyClosingRun>(
      MonthlyClosingRun(
        id: json['id'] as String,
        flatId: json['flat_id'] as String,
        billingMonth: monthRes.valueOrNull!,
        periodStartAt: DateTime.parse(json['period_start_at'] as String).toUtc(),
        periodEndAt: DateTime.parse(json['period_end_at'] as String).toUtc(),
        statementId: json['statement_id'] as String?,
        status: statusRes.valueOrNull!,
        executionContext: json['execution_context'] as String,
        attemptCount: (json['attempt_count'] as num).toInt(),
        failureReason: json['failure_reason'] as String?,
        completedAt: DateTime.parse(json['completed_at'] as String).toUtc(),
      ),
    );
  }
}

enum ClosingDisplayState { finalized, open, failed, readyToClose }

final class MonthlyClosingEligibility {
  const MonthlyClosingEligibility._();

  static ClosingDisplayState resolve({
    required BillingMonth month,
    required MonthlyStatement? statement,
    required MonthlyClosingRun? run,
    DateTime? nowUtc,
  }) {
    if (statement != null && statement.status.isFinalized) {
      return ClosingDisplayState.finalized;
    }
    final now = (nowUtc ?? DateTime.now()).toUtc();
    if (now.isBefore(month.periodEndUtc)) {
      return ClosingDisplayState.open;
    }
    if (run != null && run.status.isFailed) {
      return ClosingDisplayState.failed;
    }
    return ClosingDisplayState.readyToClose;
  }
}
