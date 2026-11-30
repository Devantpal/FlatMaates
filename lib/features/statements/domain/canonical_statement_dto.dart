import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../expenses/domain/expense_draft_models.dart';
import '../../members/domain/membership_models.dart';
import 'monthly_statement_models.dart';

/// Deterministic integer-only formatters for exported statements.
final class StatementFormatters {
  const StatementFormatters._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats integer paise to grouped INR string (e.g. `123456` -> `₹1,234.56`).
  /// Uses strictly integer arithmetic (`~/` and `%`), never `double`.
  static String formatInr(int paise) {
    final isNeg = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ Money.paisePerRupee;
    final rem = (absPaise % Money.paisePerRupee).toString().padLeft(2, '0');
    final groupedRupees = _groupIndianDigits(rupees.toString());
    return '${isNeg ? '-' : ''}₹$groupedRupees.$rem';
  }

  static String _groupIndianDigits(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final prefix = digits.substring(0, digits.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < prefix.length; i++) {
      final remaining = prefix.length - i;
      buf.write(prefix[i]);
      if (remaining > 1 && remaining % 2 == 1) {
        buf.write(',');
      }
    }
    buf.write(',');
    buf.write(lastThree);
    return buf.toString();
  }

  /// Formats a half-open `[periodStartAt, periodEndAt)` range into an inclusive
  /// human-readable period label (e.g. `01 Nov 2026 - 30 Nov 2026`).
  static String formatPeriodRange(DateTime periodStartAt, DateTime periodEndAt) {
    final startUtc = periodStartAt.toUtc();
    final inclusiveEndUtc =
        periodEndAt.toUtc().subtract(const Duration(seconds: 1));
    return '${_formatDate(startUtc)} - ${_formatDate(inclusiveEndUtc)}';
  }

  static String formatMonthYear(BillingMonth month) =>
      '${_fullMonthName(month.month)} ${month.year}';

  static String formatTimestampUtc(DateTime dt) {
    final u = dt.toUtc();
    final hh = u.hour.toString().padLeft(2, '0');
    final mm = u.minute.toString().padLeft(2, '0');
    return '${_formatDate(u)} $hh:$mm UTC';
  }

  static String _formatDate(DateTime u) {
    final dd = u.day.toString().padLeft(2, '0');
    final mmm = _months[u.month - 1];
    return '$dd $mmm ${u.year}';
  }

  static String _fullMonthName(int month) => const [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ][month - 1];
}

final class CanonicalStatementCategoryDto {
  const CanonicalStatementCategoryDto({
    required this.category,
    required this.amountPaise,
    required this.expenseCount,
  });

  final ExpenseCategory category;
  final int amountPaise;
  final int expenseCount;
}

final class CanonicalStatementMemberDto {
  const CanonicalStatementMemberDto({
    required this.memberId,
    required this.displayName,
    this.role,
    required this.totalPaidPaise,
    required this.totalSharePaise,
    required this.netPositionPaise,
    required this.settlementPaidPaise,
    required this.settlementReceivedPaise,
    required this.closingOutstandingPaise,
  });

  final String memberId;
  final String displayName;
  final FlatRole? role;
  final int totalPaidPaise;
  final int totalSharePaise;
  final int netPositionPaise;
  final int settlementPaidPaise;
  final int settlementReceivedPaise;
  final int closingOutstandingPaise;
}

/// Immutable canonical export DTO derived strictly from a FINALIZED
/// [MonthlyStatementDetail] snapshot.
///
/// Never recalculates totals from operational tables (`expenses`,
/// `expense_splits`, `ledger_entries`, or `settlements`).
final class CanonicalStatementDto {
  const CanonicalStatementDto._({
    required this.statementId,
    required this.flatId,
    required this.flatName,
    required this.billingMonth,
    required this.periodStartAt,
    required this.periodEndAt,
    required this.status,
    required this.generatedAt,
    required this.finalizedAt,
    required this.totalExpensePaise,
    required this.totalCreditsPaise,
    required this.totalDebitsPaise,
    required this.totalCompletedSettlementPaise,
    required this.totalPendingSettlementPaise,
    required this.totalCancelledSettlementPaise,
    required this.closingNetBalancePaise,
    required this.categories,
    required this.members,
  });

  final String statementId;
  final String flatId;
  final String flatName;
  final BillingMonth billingMonth;
  final DateTime periodStartAt;
  final DateTime periodEndAt;
  final StatementStatus status;
  final DateTime generatedAt;
  final DateTime finalizedAt;
  final int totalExpensePaise;
  final int totalCreditsPaise;
  final int totalDebitsPaise;
  final int totalCompletedSettlementPaise;
  final int totalPendingSettlementPaise;
  final int totalCancelledSettlementPaise;
  final int closingNetBalancePaise;
  final List<CanonicalStatementCategoryDto> categories;
  final List<CanonicalStatementMemberDto> members;

  /// Enforces export authorization and snapshot integrity before creating the DTO.
  ///
  /// - Requires [actorMember] to be an ACTIVE member of the statement's flat.
  /// - Requires `statement.status == StatementStatus.finalized` (blocks DRAFT export).
  /// - Validates internal snapshot consistency without recalculating from raw tables.
  static Result<CanonicalStatementDto> fromFinalizedDetail({
    required MonthlyStatementDetail detail,
    required String flatName,
    required List<FlatMember> members,
    required FlatMember? actorMember,
  }) {
    final stmt = detail.statement;

    if (actorMember == null ||
        !actorMember.status.isActive ||
        actorMember.flatId != stmt.flatId) {
      return const Failure<CanonicalStatementDto>(
        AuthorizationError(
          userMessage: 'Only active flat members can export statements.',
          developerMessage: 'Actor is not an active member of statement flat',
        ),
      );
    }

    if (!stmt.status.isFinalized || stmt.finalizedAt == null) {
      return const Failure<CanonicalStatementDto>(
        AuthorizationError(
          userMessage: 'Only finalized monthly statements can be exported.',
          developerMessage: 'Attempted export of non-finalized statement',
        ),
      );
    }

    final consistency = MonthlyStatementValidators.validateConsistency(detail);
    if (consistency.isFailure) {
      return Failure<CanonicalStatementDto>(consistency.failureOrNull!);
    }

    final memberById = {for (final m in members) m.id: m};

    final categoryDtos = detail.categories
        .map(
          (c) => CanonicalStatementCategoryDto(
            category: c.category,
            amountPaise: c.totalPaise,
            expenseCount: c.expenseCount,
          ),
        )
        .toList()
      ..sort((a, b) {
        final cmp = b.amountPaise.compareTo(a.amountPaise);
        return cmp != 0
            ? cmp
            : a.category.dbValue.compareTo(b.category.dbValue);
      });

    final memberDtos = detail.members.map((m) {
      final profile = memberById[m.memberId];
      final name = (profile?.fullName.trim().isNotEmpty ?? false)
          ? profile!.fullName.trim()
          : 'FlatMaates Member';
      return CanonicalStatementMemberDto(
        memberId: m.memberId,
        displayName: name,
        role: profile?.role,
        totalPaidPaise: m.totalPaidPaise,
        totalSharePaise: m.totalSharePaise,
        netPositionPaise: m.netPositionPaise,
        settlementPaidPaise: m.settlementPaidPaise,
        settlementReceivedPaise: m.settlementReceivedPaise,
        closingOutstandingPaise: m.closingOutstandingPaise,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = a.displayName.compareTo(b.displayName);
        return cmp != 0 ? cmp : a.memberId.compareTo(b.memberId);
      });

    final safeFlatName =
        flatName.trim().isEmpty ? 'FlatMaates Flat' : flatName.trim();

    return Success<CanonicalStatementDto>(
      CanonicalStatementDto._(
        statementId: stmt.id,
        flatId: stmt.flatId,
        flatName: safeFlatName,
        billingMonth: stmt.billingMonth,
        periodStartAt: stmt.periodStartAt,
        periodEndAt: stmt.periodEndAt,
        status: stmt.status,
        generatedAt: stmt.generatedAt,
        finalizedAt: stmt.finalizedAt!,
        totalExpensePaise: stmt.totalExpensePaise,
        totalCreditsPaise: stmt.totalCreditsPaise,
        totalDebitsPaise: stmt.totalDebitsPaise,
        totalCompletedSettlementPaise: stmt.totalCompletedSettlementPaise,
        totalPendingSettlementPaise: stmt.totalPendingSettlementPaise,
        totalCancelledSettlementPaise: stmt.totalCancelledSettlementPaise,
        closingNetBalancePaise: stmt.closingNetBalancePaise,
        categories: List.unmodifiable(categoryDtos),
        members: List.unmodifiable(memberDtos),
      ),
    );
  }
}
