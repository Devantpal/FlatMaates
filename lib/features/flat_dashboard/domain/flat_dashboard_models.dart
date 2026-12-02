/// Active member preview item shown on the dashboard.
final class DashboardMemberPreview {
  const DashboardMemberPreview({
    required this.memberId,
    required this.fullName,
    required this.role,
  });

  final String memberId;
  final String fullName;
  final String role;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'F';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory DashboardMemberPreview.fromJson(Map<String, dynamic> json) {
    return DashboardMemberPreview(
      memberId: (json['member_id'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? 'Flatmate',
      role: (json['role'] as String?) ?? 'MEMBER',
    );
  }

  Map<String, dynamic> toJson() => {
        'member_id': memberId,
        'full_name': fullName,
        'role': role,
      };
}

/// Due or overdue utility bill preview item shown in dashboard attention.
final class DashboardDueBillPreview {
  const DashboardDueBillPreview({
    required this.id,
    required this.name,
    required this.category,
    required this.expectedAmountPaise,
    required this.dueDate,
    required this.status,
  });

  final String id;
  final String name;
  final String category;
  final int expectedAmountPaise;
  final DateTime dueDate;
  final String status;

  factory DashboardDueBillPreview.fromJson(Map<String, dynamic> json) {
    return DashboardDueBillPreview(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Utility Bill',
      category: (json['category'] as String?) ?? 'OTHER',
      expectedAmountPaise:
          (json['expected_amount_paise'] as num?)?.toInt() ?? 0,
      dueDate: DateTime.tryParse((json['due_date'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      status: (json['status'] as String?) ?? 'PENDING',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'expected_amount_paise': expectedAmountPaise,
        'due_date': dueDate.toUtc().toIso8601String(),
        'status': status,
      };
}

/// Monthly expense point for the dashboard trend chart.
final class DashboardMonthlyPoint {
  const DashboardMonthlyPoint({
    required this.monthKey,
    required this.totalPaise,
  });

  final String monthKey;
  final int totalPaise;

  factory DashboardMonthlyPoint.fromJson(Map<String, dynamic> json) {
    return DashboardMonthlyPoint(
      monthKey: (json['month_key'] as String?) ?? '',
      totalPaise: (json['total_paise'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'month_key': monthKey,
        'total_paise': totalPaise,
      };
}

/// Recent shared flat expense item shown on the dashboard.
final class DashboardRecentExpense {
  const DashboardRecentExpense({
    required this.id,
    required this.description,
    required this.category,
    required this.amountPaise,
    required this.occurredAt,
    required this.payerMemberId,
    required this.payerName,
  });

  final String id;
  final String description;
  final String category;
  final int amountPaise;
  final DateTime occurredAt;
  final String payerMemberId;
  final String payerName;

  factory DashboardRecentExpense.fromJson(Map<String, dynamic> json) {
    return DashboardRecentExpense(
      id: (json['id'] as String?) ?? '',
      description: (json['description'] as String?) ?? 'Expense',
      category: (json['category'] as String?) ?? 'OTHER',
      amountPaise: (json['amount_paise'] as num?)?.toInt() ?? 0,
      occurredAt: DateTime.tryParse((json['occurred_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      payerMemberId: (json['payer_member_id'] as String?) ?? '',
      payerName: (json['payer_name'] as String?) ?? 'Flatmate',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'category': category,
        'amount_paise': amountPaise,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
        'payer_member_id': payerMemberId,
        'payer_name': payerName,
      };
}

/// Recent personal transaction or repayment item shown separately from shared expenses.
final class DashboardRecentPersonalActivity {
  const DashboardRecentPersonalActivity({
    required this.id,
    required this.kind,
    required this.amountPaise,
    required this.description,
    required this.occurredAt,
    required this.fromMemberId,
    required this.fromName,
    required this.toMemberId,
    required this.toName,
  });

  final String id;
  final String kind; // 'TRANSACTION' or 'REPAYMENT'
  final int amountPaise;
  final String? description;
  final DateTime occurredAt;
  final String fromMemberId;
  final String fromName;
  final String toMemberId;
  final String toName;

  factory DashboardRecentPersonalActivity.fromJson(Map<String, dynamic> json) {
    return DashboardRecentPersonalActivity(
      id: (json['id'] as String?) ?? '',
      kind: (json['kind'] as String?) ?? 'TRANSACTION',
      amountPaise: (json['amount_paise'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      occurredAt: DateTime.tryParse((json['occurred_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      fromMemberId: (json['from_member_id'] as String?) ?? '',
      fromName: (json['from_name'] as String?) ?? 'Flatmate',
      toMemberId: (json['to_member_id'] as String?) ?? '',
      toName: (json['to_name'] as String?) ?? 'Flatmate',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'amount_paise': amountPaise,
        'description': description,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
        'from_member_id': fromMemberId,
        'from_name': fromName,
        'to_member_id': toMemberId,
        'to_name': toName,
      };
}

/// Authoritative Flat Dashboard summary combining shared and personal domain summaries
/// while keeping their accounting values strictly separated.
final class FlatDashboardSummary {
  const FlatDashboardSummary({
    required this.flatId,
    required this.flatName,
    this.flatDescription,
    required this.flatStatus,
    required this.callerMemberId,
    required this.callerRole,
    required this.activeMembersCount,
    required this.totalMembersCount,
    this.activeMembersPreview = const [],
    required this.currentMonthExpensePaise,
    required this.lastMonthExpensePaise,
    required this.averageMonthlyExpensePaise,
    required this.completedMonthsCount,
    this.callerPaidThisMonthPaise = 0,
    this.callerShareThisMonthPaise = 0,
    required this.monthlySeries,
    required this.sharedBalancePaise,
    required this.pendingApprovalsCount,
    required this.pendingSettlementsCount,
    required this.pendingPersonalRepaymentsCount,
    required this.finalizedStatementsCount,
    this.pendingBillsCount = 0,
    this.overdueBillsCount = 0,
    this.dueBillsPreview = const [],
    required this.personalGivenPaise,
    required this.personalReceivedPaise,
    required this.personalNetPaise,
    required this.personalOwedToYouPaise,
    required this.personalYouOwePaise,
    required this.recentExpenses,
    required this.recentPersonalActivity,
    this.isFromCache = false,
  });

  final String flatId;
  final String flatName;
  final String? flatDescription;
  final String flatStatus;
  final String callerMemberId;
  final String callerRole;
  final int activeMembersCount;
  final int totalMembersCount;
  final List<DashboardMemberPreview> activeMembersPreview;
  final int currentMonthExpensePaise;
  final int lastMonthExpensePaise;
  final int averageMonthlyExpensePaise;
  final int completedMonthsCount;
  final int callerPaidThisMonthPaise;
  final int callerShareThisMonthPaise;
  final List<DashboardMonthlyPoint> monthlySeries;
  final int sharedBalancePaise;
  final int pendingApprovalsCount;
  final int pendingSettlementsCount;
  final int pendingPersonalRepaymentsCount;
  final int finalizedStatementsCount;
  final int pendingBillsCount;
  final int overdueBillsCount;
  final List<DashboardDueBillPreview> dueBillsPreview;
  final int personalGivenPaise;
  final int personalReceivedPaise;
  final int personalNetPaise;
  final int personalOwedToYouPaise;
  final int personalYouOwePaise;
  final List<DashboardRecentExpense> recentExpenses;
  final List<DashboardRecentPersonalActivity> recentPersonalActivity;
  final bool isFromCache;

  bool get canManageFlat => callerRole == 'OWNER' || callerRole == 'ADMIN';

  /// Percentage change from last month to current month, or `null` if last month was zero.
  double? get monthOverMonthChangePercent {
    if (lastMonthExpensePaise <= 0) return null;
    return ((currentMonthExpensePaise - lastMonthExpensePaise) /
            lastMonthExpensePaise) *
        100.0;
  }

  bool get hasPendingActions =>
      pendingApprovalsCount > 0 ||
      pendingSettlementsCount > 0 ||
      pendingPersonalRepaymentsCount > 0 ||
      finalizedStatementsCount > 0;

  FlatDashboardSummary copyWith({bool? isFromCache}) {
    return FlatDashboardSummary(
      flatId: flatId,
      flatName: flatName,
      flatDescription: flatDescription,
      flatStatus: flatStatus,
      callerMemberId: callerMemberId,
      callerRole: callerRole,
      activeMembersCount: activeMembersCount,
      totalMembersCount: totalMembersCount,
      activeMembersPreview: activeMembersPreview,
      currentMonthExpensePaise: currentMonthExpensePaise,
      lastMonthExpensePaise: lastMonthExpensePaise,
      averageMonthlyExpensePaise: averageMonthlyExpensePaise,
      completedMonthsCount: completedMonthsCount,
      callerPaidThisMonthPaise: callerPaidThisMonthPaise,
      callerShareThisMonthPaise: callerShareThisMonthPaise,
      monthlySeries: monthlySeries,
      sharedBalancePaise: sharedBalancePaise,
      pendingApprovalsCount: pendingApprovalsCount,
      pendingSettlementsCount: pendingSettlementsCount,
      pendingPersonalRepaymentsCount: pendingPersonalRepaymentsCount,
      finalizedStatementsCount: finalizedStatementsCount,
      pendingBillsCount: pendingBillsCount,
      overdueBillsCount: overdueBillsCount,
      dueBillsPreview: dueBillsPreview,
      personalGivenPaise: personalGivenPaise,
      personalReceivedPaise: personalReceivedPaise,
      personalNetPaise: personalNetPaise,
      personalOwedToYouPaise: personalOwedToYouPaise,
      personalYouOwePaise: personalYouOwePaise,
      recentExpenses: recentExpenses,
      recentPersonalActivity: recentPersonalActivity,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }

  factory FlatDashboardSummary.fromJson(
    Map<String, dynamic> json, {
    bool isFromCache = false,
  }) {
    final flat = (json['flat'] as Map<String, dynamic>?) ?? const {};
    final caller = (json['caller'] as Map<String, dynamic>?) ?? const {};
    final members = (json['members'] as Map<String, dynamic>?) ?? const {};
    final shared =
        (json['shared_expenses'] as Map<String, dynamic>?) ?? const {};
    final pending = (json['pending'] as Map<String, dynamic>?) ?? const {};
    final personal =
        (json['personal_summary'] as Map<String, dynamic>?) ?? const {};

    final rawPreview = (members['preview'] as List<dynamic>?) ?? const [];
    final rawDueBills = (json['due_bills_preview'] as List<dynamic>?) ?? const [];
    final rawSeries = (shared['monthly_series'] as List<dynamic>?) ?? const [];
    final rawExpenses = (json['recent_expenses'] as List<dynamic>?) ?? const [];
    final rawPersonal =
        (json['recent_personal_activity'] as List<dynamic>?) ?? const [];

    return FlatDashboardSummary(
      flatId: (flat['id'] as String?) ?? '',
      flatName: (flat['name'] as String?) ?? 'Flat',
      flatDescription: flat['description'] as String?,
      flatStatus: (flat['status'] as String?) ?? 'ACTIVE',
      callerMemberId: (caller['member_id'] as String?) ?? '',
      callerRole: (caller['role'] as String?) ?? 'MEMBER',
      activeMembersCount: (members['active_count'] as num?)?.toInt() ?? 0,
      totalMembersCount: (members['total_count'] as num?)?.toInt() ?? 0,
      activeMembersPreview: rawPreview
          .whereType<Map<String, dynamic>>()
          .map(DashboardMemberPreview.fromJson)
          .toList(),
      currentMonthExpensePaise:
          (shared['current_month_paise'] as num?)?.toInt() ?? 0,
      lastMonthExpensePaise:
          (shared['last_month_paise'] as num?)?.toInt() ?? 0,
      averageMonthlyExpensePaise:
          (shared['average_monthly_paise'] as num?)?.toInt() ?? 0,
      completedMonthsCount:
          (shared['completed_months_count'] as num?)?.toInt() ?? 0,
      callerPaidThisMonthPaise:
          (shared['caller_paid_this_month_paise'] as num?)?.toInt() ?? 0,
      callerShareThisMonthPaise:
          (shared['caller_share_this_month_paise'] as num?)?.toInt() ?? 0,
      monthlySeries: rawSeries
          .whereType<Map<String, dynamic>>()
          .map(DashboardMonthlyPoint.fromJson)
          .toList(),
      sharedBalancePaise:
          (json['shared_balance_paise'] as num?)?.toInt() ?? 0,
      pendingApprovalsCount:
          (pending['approvals_count'] as num?)?.toInt() ?? 0,
      pendingSettlementsCount:
          (pending['settlements_count'] as num?)?.toInt() ?? 0,
      pendingPersonalRepaymentsCount:
          (pending['personal_repayments_count'] as num?)?.toInt() ?? 0,
      finalizedStatementsCount:
          (pending['finalized_statements_count'] as num?)?.toInt() ?? 0,
      pendingBillsCount:
          (pending['pending_bills_count'] as num?)?.toInt() ?? 0,
      overdueBillsCount:
          (pending['overdue_bills_count'] as num?)?.toInt() ?? 0,
      dueBillsPreview: rawDueBills
          .whereType<Map<String, dynamic>>()
          .map(DashboardDueBillPreview.fromJson)
          .toList(),
      personalGivenPaise: (personal['given_paise'] as num?)?.toInt() ?? 0,
      personalReceivedPaise: (personal['received_paise'] as num?)?.toInt() ?? 0,
      personalNetPaise: (personal['net_paise'] as num?)?.toInt() ?? 0,
      personalOwedToYouPaise:
          (personal['owed_to_you_paise'] as num?)?.toInt() ?? 0,
      personalYouOwePaise: (personal['you_owe_paise'] as num?)?.toInt() ?? 0,
      recentExpenses: rawExpenses
          .whereType<Map<String, dynamic>>()
          .map(DashboardRecentExpense.fromJson)
          .toList(),
      recentPersonalActivity: rawPersonal
          .whereType<Map<String, dynamic>>()
          .map(DashboardRecentPersonalActivity.fromJson)
          .toList(),
      isFromCache: isFromCache,
    );
  }

  Map<String, dynamic> toJson() => {
        'flat': {
          'id': flatId,
          'name': flatName,
          'description': flatDescription,
          'status': flatStatus,
        },
        'caller': {
          'member_id': callerMemberId,
          'role': callerRole,
        },
        'members': {
          'active_count': activeMembersCount,
          'total_count': totalMembersCount,
          'preview': activeMembersPreview.map((e) => e.toJson()).toList(),
        },
        'shared_expenses': {
          'current_month_paise': currentMonthExpensePaise,
          'last_month_paise': lastMonthExpensePaise,
          'average_monthly_paise': averageMonthlyExpensePaise,
          'completed_months_count': completedMonthsCount,
          'caller_paid_this_month_paise': callerPaidThisMonthPaise,
          'caller_share_this_month_paise': callerShareThisMonthPaise,
          'monthly_series': monthlySeries.map((e) => e.toJson()).toList(),
        },
        'shared_balance_paise': sharedBalancePaise,
        'pending': {
          'approvals_count': pendingApprovalsCount,
          'settlements_count': pendingSettlementsCount,
          'personal_repayments_count': pendingPersonalRepaymentsCount,
          'finalized_statements_count': finalizedStatementsCount,
          'pending_bills_count': pendingBillsCount,
          'overdue_bills_count': overdueBillsCount,
        },
        'due_bills_preview': dueBillsPreview.map((e) => e.toJson()).toList(),
        'personal_summary': {
          'given_paise': personalGivenPaise,
          'received_paise': personalReceivedPaise,
          'net_paise': personalNetPaise,
          'owed_to_you_paise': personalOwedToYouPaise,
          'you_owe_paise': personalYouOwePaise,
        },
        'recent_expenses': recentExpenses.map((e) => e.toJson()).toList(),
        'recent_personal_activity':
            recentPersonalActivity.map((e) => e.toJson()).toList(),
      };
}
