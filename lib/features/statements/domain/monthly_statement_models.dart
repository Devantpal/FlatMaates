import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../expenses/domain/expense_draft_models.dart';

/// Canonical `YYYY-MM` monthly period with UTC half-open boundaries:
/// `[periodStartUtc, periodEndUtc)`.
final class BillingMonth {
  const BillingMonth._(this.year, this.month);

  final int year;
  final int month;

  static final RegExp _pattern = RegExp(r'^(\d{4})-(0[1-9]|1[0-2])$');

  static Result<BillingMonth> parse(String raw) {
    final trimmed = raw.trim();
    final match = _pattern.firstMatch(trimmed);
    if (match == null) {
      return Failure<BillingMonth>(
        ValidationError(
          userMessage: 'Invalid month format. Expected YYYY-MM.',
          developerMessage: 'Invalid BillingMonth: $raw',
        ),
      );
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    if (year < 2000 || year > 2100) {
      return Failure<BillingMonth>(
        ValidationError(
          userMessage: 'Year must be between 2000 and 2100.',
          developerMessage: 'BillingMonth year out of range: $year',
        ),
      );
    }
    return Success<BillingMonth>(BillingMonth._(year, month));
  }

  factory BillingMonth.fromDate(DateTime date) {
    final utc = date.toUtc();
    return BillingMonth._(utc.year, utc.month);
  }

  factory BillingMonth.of(int year, int month) {
    if (year < 2000 || year > 2100 || month < 1 || month > 12) {
      throw ArgumentError('Invalid BillingMonth: $year-$month');
    }
    return BillingMonth._(year, month);
  }

  String get value => '$year-${month.toString().padLeft(2, '0')}';

  /// Inclusive UTC start of the month: `YYYY-MM-01 00:00:00Z`.
  DateTime get periodStartUtc => DateTime.utc(year, month, 1);

  /// Exclusive UTC end of the month: start of the next month.
  DateTime get periodEndUtc =>
      month == 12 ? DateTime.utc(year + 1, 1, 1) : DateTime.utc(year, month + 1, 1);

  bool containsUtc(DateTime timestamp) {
    final utc = timestamp.toUtc();
    return !utc.isBefore(periodStartUtc) && utc.isBefore(periodEndUtc);
  }

  BillingMonth previous() =>
      month == 1 ? BillingMonth._(year - 1, 12) : BillingMonth._(year, month - 1);

  BillingMonth next() =>
      month == 12 ? BillingMonth._(year + 1, 1) : BillingMonth._(year, month + 1);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillingMonth && other.year == year && other.month == month);

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => value;
}

enum StatementStatus {
  draft('DRAFT'),
  finalized('FINALIZED');

  const StatementStatus(this.dbValue);
  final String dbValue;

  bool get isDraft => this == draft;
  bool get isFinalized => this == finalized;

  static Result<StatementStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in StatementStatus.values) {
      if (s.dbValue == normalized) return Success<StatementStatus>(s);
    }
    return Failure<StatementStatus>(
      ValidationError(
        userMessage: 'Invalid statement status.',
        developerMessage: 'Unrecognized StatementStatus: $raw',
      ),
    );
  }
}

/// Authoritative monthly financial closing / reporting snapshot header.
final class MonthlyStatement {
  const MonthlyStatement({
    required this.id,
    required this.flatId,
    required this.billingMonth,
    required this.periodStartAt,
    required this.periodEndAt,
    required this.status,
    required this.generatedAt,
    required this.generatedBy,
    this.finalizedAt,
    this.finalizedBy,
    required this.totalExpensePaise,
    required this.totalCreditsPaise,
    required this.totalDebitsPaise,
    required this.totalCompletedSettlementPaise,
    required this.totalPendingSettlementPaise,
    required this.totalCancelledSettlementPaise,
    required this.closingNetBalancePaise,
  });

  final String id;
  final String flatId;
  final BillingMonth billingMonth;
  final DateTime periodStartAt;
  final DateTime periodEndAt;
  final StatementStatus status;
  final DateTime generatedAt;
  final String generatedBy;
  final DateTime? finalizedAt;
  final String? finalizedBy;
  final int totalExpensePaise;
  final int totalCreditsPaise;
  final int totalDebitsPaise;
  final int totalCompletedSettlementPaise;
  final int totalPendingSettlementPaise;
  final int totalCancelledSettlementPaise;
  final int closingNetBalancePaise;

  Money get totalExpense => Money.fromPaise(totalExpensePaise);
  Money get totalCompletedSettlement =>
      Money.fromPaise(totalCompletedSettlementPaise);
  Money get totalPendingSettlement =>
      Money.fromPaise(totalPendingSettlementPaise);
  Money get totalCancelledSettlement =>
      Money.fromPaise(totalCancelledSettlementPaise);
  Money get closingNetBalance => Money.fromPaise(closingNetBalancePaise);

  static Result<MonthlyStatement> fromJson(Map<String, dynamic> json) {
    final monthRes = BillingMonth.parse(json['billing_month'] as String);
    if (monthRes.isFailure) {
      return Failure<MonthlyStatement>(monthRes.failureOrNull!);
    }
    final statusRes = StatementStatus.fromDbValue(json['status'] as String);
    if (statusRes.isFailure) {
      return Failure<MonthlyStatement>(statusRes.failureOrNull!);
    }
    return Success<MonthlyStatement>(
      MonthlyStatement(
        id: json['id'] as String,
        flatId: json['flat_id'] as String,
        billingMonth: monthRes.valueOrNull!,
        periodStartAt: DateTime.parse(json['period_start_at'] as String).toUtc(),
        periodEndAt: DateTime.parse(json['period_end_at'] as String).toUtc(),
        status: statusRes.valueOrNull!,
        generatedAt: DateTime.parse(json['generated_at'] as String).toUtc(),
        generatedBy: json['generated_by'] as String,
        finalizedAt: json['finalized_at'] == null
            ? null
            : DateTime.parse(json['finalized_at'] as String).toUtc(),
        finalizedBy: json['finalized_by'] as String?,
        totalExpensePaise: (json['total_expense_paise'] as num).toInt(),
        totalCreditsPaise: (json['total_credits_paise'] as num).toInt(),
        totalDebitsPaise: (json['total_debits_paise'] as num).toInt(),
        totalCompletedSettlementPaise:
            (json['total_completed_settlement_paise'] as num).toInt(),
        totalPendingSettlementPaise:
            (json['total_pending_settlement_paise'] as num).toInt(),
        totalCancelledSettlementPaise:
            (json['total_cancelled_settlement_paise'] as num).toInt(),
        closingNetBalancePaise:
            (json['closing_net_balance_paise'] as num).toInt(),
      ),
    );
  }
}

final class StatementCategorySummary {
  const StatementCategorySummary({
    required this.id,
    required this.statementId,
    required this.flatId,
    required this.category,
    required this.totalPaise,
    required this.expenseCount,
  });

  final String id;
  final String statementId;
  final String flatId;
  final ExpenseCategory category;
  final int totalPaise;
  final int expenseCount;

  Money get total => Money.fromPaise(totalPaise);

  static Result<StatementCategorySummary> fromJson(Map<String, dynamic> json) {
    final catRes = ExpenseCategory.fromDbValue(json['category'] as String);
    if (catRes.isFailure) {
      return Failure<StatementCategorySummary>(catRes.failureOrNull!);
    }
    return Success<StatementCategorySummary>(
      StatementCategorySummary(
        id: json['id'] as String,
        statementId: json['statement_id'] as String,
        flatId: json['flat_id'] as String,
        category: catRes.valueOrNull!,
        totalPaise: (json['total_paise'] as num).toInt(),
        expenseCount: (json['expense_count'] as num).toInt(),
      ),
    );
  }
}

final class StatementMemberSummary {
  const StatementMemberSummary({
    required this.id,
    required this.statementId,
    required this.flatId,
    required this.memberId,
    required this.totalPaidPaise,
    required this.totalSharePaise,
    required this.netPositionPaise,
    required this.settlementPaidPaise,
    required this.settlementReceivedPaise,
    required this.closingOutstandingPaise,
  });

  final String id;
  final String statementId;
  final String flatId;
  final String memberId;
  final int totalPaidPaise;
  final int totalSharePaise;
  final int netPositionPaise;
  final int settlementPaidPaise;
  final int settlementReceivedPaise;
  final int closingOutstandingPaise;

  Money get totalPaid => Money.fromPaise(totalPaidPaise);
  Money get totalShare => Money.fromPaise(totalSharePaise);
  Money get netPosition => Money.fromPaise(netPositionPaise);
  Money get settlementPaid => Money.fromPaise(settlementPaidPaise);
  Money get settlementReceived => Money.fromPaise(settlementReceivedPaise);
  Money get closingOutstanding => Money.fromPaise(closingOutstandingPaise);

  factory StatementMemberSummary.fromJson(Map<String, dynamic> json) {
    return StatementMemberSummary(
      id: json['id'] as String,
      statementId: json['statement_id'] as String,
      flatId: json['flat_id'] as String,
      memberId: json['member_id'] as String,
      totalPaidPaise: (json['total_paid_paise'] as num).toInt(),
      totalSharePaise: (json['total_share_paise'] as num).toInt(),
      netPositionPaise: (json['net_position_paise'] as num).toInt(),
      settlementPaidPaise: (json['settlement_paid_paise'] as num).toInt(),
      settlementReceivedPaise: (json['settlement_received_paise'] as num).toInt(),
      closingOutstandingPaise: (json['closing_outstanding_paise'] as num).toInt(),
    );
  }
}

final class MonthlyStatementDetail {
  const MonthlyStatementDetail({
    required this.statement,
    required this.categories,
    required this.members,
  });

  final MonthlyStatement statement;
  final List<StatementCategorySummary> categories;
  final List<StatementMemberSummary> members;
}

final class MonthlyStatementValidators {
  const MonthlyStatementValidators._();

  static Result<void> validateConsistency(MonthlyStatementDetail detail) {
    final s = detail.statement;
    if (s.totalExpensePaise < 0 ||
        s.totalCreditsPaise < 0 ||
        s.totalDebitsPaise < 0 ||
        s.totalCompletedSettlementPaise < 0 ||
        s.totalPendingSettlementPaise < 0 ||
        s.totalCancelledSettlementPaise < 0) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Statement contains invalid negative totals.',
          developerMessage: 'Negative monetary total in MonthlyStatement',
        ),
      );
    }
    if (s.totalCreditsPaise != s.totalDebitsPaise) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Statement ledger credits and debits do not balance.',
          developerMessage: 'totalCreditsPaise != totalDebitsPaise',
        ),
      );
    }
    final catSum = detail.categories.fold<int>(0, (sum, c) => sum + c.totalPaise);
    if (catSum != s.totalExpensePaise) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Category totals do not match total monthly expenses.',
          developerMessage: 'Category sum mismatch',
        ),
      );
    }
    final paidSum =
        detail.members.fold<int>(0, (sum, m) => sum + m.totalPaidPaise);
    final shareSum =
        detail.members.fold<int>(0, (sum, m) => sum + m.totalSharePaise);
    final settlePaidSum =
        detail.members.fold<int>(0, (sum, m) => sum + m.settlementPaidPaise);
    final settleRecvSum =
        detail.members.fold<int>(0, (sum, m) => sum + m.settlementReceivedPaise);
    final closingSum =
        detail.members.fold<int>(0, (sum, m) => sum + m.closingOutstandingPaise);

    if (paidSum != s.totalCreditsPaise || shareSum != s.totalDebitsPaise) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Member paid/share totals do not reconcile.',
          developerMessage: 'Member ledger sum mismatch',
        ),
      );
    }
    if (settlePaidSum != s.totalCompletedSettlementPaise ||
        settleRecvSum != s.totalCompletedSettlementPaise) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Member settlement totals do not reconcile.',
          developerMessage: 'Member settlement sum mismatch',
        ),
      );
    }
    if (closingSum != s.closingNetBalancePaise) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Member closing balances do not reconcile.',
          developerMessage: 'Member closing balance sum mismatch',
        ),
      );
    }
    return const Success<void>(null);
  }
}
