import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Reference Pages 4 & 10: Budgets screen with category budget cards and progress bars.
class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  final Map<String, int> _budgetsPaise = {
    'Groceries': 1200000,
    'Vegetables': 350000,
    'Food and Ordering': 600000,
    'Cleaning': 450000,
    'Household Items': 400000,
    'Electricity': 400000,
  };

  Future<void> _editBudget(String category) async {
    final currentRupees = (_budgetsPaise[category] ?? 0) ~/ 100;
    final ctrl = TextEditingController(text: currentRupees.toString());
    final saved = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit $category Budget'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Monthly Limit (INR)',
            prefixText: '₹ ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v != null && v >= 0) {
                Navigator.of(ctx).pop(v * 100);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != null) {
      setState(() => _budgetsPaise[category] = saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenses =
        ref.watch(flatExpensesProvider(widget.flatId)).value ?? const <Expense>[];

    final spentByCat = <String, int>{};
    for (final e in expenses) {
      final key = switch (e.category) {
        ExpenseCategory.groceries => 'Groceries',
        ExpenseCategory.food => 'Food and Ordering',
        ExpenseCategory.household => 'Household Items',
        ExpenseCategory.electricity => 'Electricity',
        _ => e.category.dbValue,
      };
      spentByCat[key] = (spentByCat[key] ?? 0) + e.amount.paise;
    }

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Budgets',
      showBack: true,
      currentTab: AppNavTab.hub,
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          14,
          AppSpacing.pageHorizontal,
          24,
        ),
        itemCount: _budgetsPaise.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final entry = _budgetsPaise.entries.elementAt(index);
          final category = entry.key;
          final limitPaise = entry.value;
          final spentPaise = spentByCat[category] ?? 0;
          final pct =
              limitPaise > 0 ? ((spentPaise * 100) / limitPaise).round() : 0;
          final ratio =
              limitPaise > 0 ? (spentPaise / limitPaise).clamp(0.0, 1.0) : 0.0;

          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${AppFormatters.inrPaise(spentPaise)} / ${AppFormatters.inrPaise(limitPaise)} ($pct%)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppButton(
                      label: 'Edit',
                      variant: AppButtonVariant.secondary,
                      expanded: false,
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      onPressed: () => _editBudget(category),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: AppColors.surfaceVariantOf(context),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      pct >= 90 ? AppColors.warning : AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
