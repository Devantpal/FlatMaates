import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../expenses/domain/expense_draft_models.dart';
import '../../expenses/domain/expense_models.dart';
import '../../expenses/presentation/expenses_providers.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../statements/export/flat_reports_export_controller.dart';

/// Reference Page 7: Analytics screen with Total Flat Spend, Variable Spend,
/// Category Share, and Paid vs Fair Share.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(flatDashboardProvider(flatId)).value;
    final allExpenses =
        ref.watch(flatExpensesProvider(flatId)).value ?? const <Expense>[];
    final expenses = allExpenses.where((e) => e.status.isActive).toList();
    final members =
        ref.watch(flatMembersProvider(flatId)).value ?? const <FlatMember>[];

    final totalSpendPaise = expenses.isNotEmpty
        ? expenses.fold<int>(0, (s, e) => s + e.amount.paise)
        : (summary?.currentMonthExpensePaise ?? 0);

    final rentPaise = expenses
        .where((e) => e.category == ExpenseCategory.rent)
        .fold<int>(0, (s, e) => s + e.amount.paise);
    final variablePaise = math.max(0, totalSpendPaise - rentPaise);

    final catMap = <String, int>{};
    for (final e in expenses) {
      final label = _catLabel(e.category);
      catMap[label] = (catMap[label] ?? 0) + e.amount.paise;
    }
    final sortedCats = catMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final activeMembers =
        members.where((m) => m.status.isActive).toList(growable: false);
    final fairSharePaise = activeMembers.isEmpty
        ? 0
        : totalSpendPaise ~/ activeMembers.length;
    final paidByMember = <String, int>{};
    for (final e in expenses) {
      final pid = e.payerMemberId ?? e.createdBy;
      paidByMember[pid] = (paidByMember[pid] ?? 0) + e.amount.paise;
    }

    return AppScaffold(
      flatId: flatId,
      title: 'Analytics',
      showBack: true,
      currentTab: AppNavTab.hub,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          14,
          AppSpacing.pageHorizontal,
          24,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Flat Spend',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppFormatters.inrPaise(totalSpendPaise),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Variable Spend',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppFormatters.inrPaise(variablePaise),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Excl. fixed rent',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Manage Category Budgets',
            onPressed: () => context.push('/flats/$flatId/budgets'),
          ),
          const SizedBox(height: 14),

          // Category Share Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Category Share',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 12),
                if (sortedCats.isEmpty)
                  Text(
                    'No expense categories recorded yet.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMutedOf(context),
                    ),
                  )
                else
                  ...sortedCats.map((entry) {
                    final pct = totalSpendPaise > 0
                        ? ((entry.value * 100) / totalSpendPaise).round()
                        : 0;
                    final ratio = totalSpendPaise > 0
                        ? (entry.value / totalSpendPaise).clamp(0.02, 1.0)
                        : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                              Text(
                                '${AppFormatters.inrPaise(entry.value)} ($pct%)',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMutedOf(context),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                              backgroundColor:
                                  AppColors.surfaceVariantOf(context),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Paid vs Fair Share Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paid vs Fair Share',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 12),
                if (activeMembers.isEmpty)
                  Text(
                    'No active members.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMutedOf(context),
                    ),
                  )
                else
                  ...activeMembers.map((m) {
                    final paid = paidByMember[m.id] ?? 0;
                    final ratio = fairSharePaise > 0
                        ? (paid / fairSharePaise).clamp(0.0, 1.0)
                        : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                m.fullName.split(' ').first,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                              Text(
                                '${AppFormatters.inrPaise(paid)} / ${AppFormatters.inrPaise(fairSharePaise)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMutedOf(context),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor:
                                  AppColors.surfaceVariantOf(context),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Export Analytics Report PDF',
            icon: Icons.picture_as_pdf_outlined,
            isLoading:
                ref.watch(flatReportsExportControllerProvider).isExporting,
            onPressed: () async {
              final res = await ref
                  .read(flatReportsExportControllerProvider.notifier)
                  .exportAnalyticsReportPdf(
                    flatId: flatId,
                    periodLabel: 'All Recorded Activity',
                  );
              if (context.mounted && res.isFailure) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(res.failureOrNull!.userMessage)),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  String _catLabel(ExpenseCategory c) {
    switch (c) {
      case ExpenseCategory.rent:
        return 'Rent';
      case ExpenseCategory.groceries:
        return 'Groceries';
      case ExpenseCategory.food:
        return 'Food and Ordering';
      case ExpenseCategory.wifi:
        return 'Wi-Fi';
      case ExpenseCategory.electricity:
        return 'Electricity';
      case ExpenseCategory.household:
        return 'Household Items';
      case ExpenseCategory.transport:
        return 'Transportation';
      case ExpenseCategory.water:
      case ExpenseCategory.gas:
        return 'Utilities';
      case ExpenseCategory.other:
        return 'Miscellaneous';
    }
  }
}
