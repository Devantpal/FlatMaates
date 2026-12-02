import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import '../domain/bill_instance_models.dart';
import '../domain/recurring_bill_models.dart';
import 'bill_instances_providers.dart';
import 'recurring_bills_providers.dart';

/// Reference Pages 9 & 27: Monthly Bills & Rent screen.
class UtilitiesScreen extends ConsumerWidget {
  const UtilitiesScreen({super.key, required this.flatId});

  final String flatId;

  (IconData, Color, Color) _categoryStyle(BillCategory c) {
    switch (c) {
      case BillCategory.rent:
        return (
          Icons.apartment_outlined,
          AppColors.accent,
          AppColors.primarySubtle,
        );
      case BillCategory.electricity:
        return (
          Icons.bolt_outlined,
          AppColors.warning,
          AppColors.warningIconBg,
        );
      case BillCategory.wifi:
        return (
          Icons.wifi,
          AppColors.success,
          AppColors.successSurface,
        );
      case BillCategory.water:
        return (
          Icons.water_drop_outlined,
          AppColors.info,
          AppColors.infoSurface,
        );
      case BillCategory.gas:
        return (
          Icons.local_fire_department_outlined,
          AppColors.warning,
          AppColors.warningIconBg,
        );
      case BillCategory.other:
        return (
          Icons.receipt_long_outlined,
          AppColors.textSecondary,
          AppColors.surfaceVariant,
        );
    }
  }

  Future<void> _showCreateUtilityDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    var selectedCategory = BillCategory.electricity;
    var dueDay = 5;
    var reminderDaysBefore = 3;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Utility Bill'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<BillCategory>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: BillCategory.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.dbValue),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => selectedCategory = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bill Name (e.g. BESCOM Electricity)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Expected Amount (INR)',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: dueDay,
                  decoration: const InputDecoration(labelText: 'Monthly Due Day'),
                  items: List.generate(28, (i) => i + 1)
                      .map(
                        (d) => DropdownMenuItem(
                          value: d,
                          child: Text('Day $d of month'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => dueDay = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: reminderDaysBefore,
                  decoration: const InputDecoration(
                    labelText: 'Reminder Before Due Date',
                  ),
                  items: const [0, 1, 2, 3, 5, 7]
                      .map(
                        (d) => DropdownMenuItem(
                          value: d,
                          child: Text(d == 0
                              ? 'On due date'
                              : '$d day${d == 1 ? '' : 's'} before'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => reminderDaysBefore = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (created != true) return;
    final parsed = Money.tryParseInr(amountCtrl.text.trim());
    if (parsed == null || nameCtrl.text.trim().isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid name and amount.')),
        );
      }
      return;
    }

    final billRes = await ref.read(recurringBillsRepositoryProvider).createBill(
          flatId: flatId,
          name: nameCtrl.text.trim(),
          category: selectedCategory,
          expectedAmount: parsed,
          dueDay: dueDay,
          reminderDaysBefore: reminderDaysBefore,
        );

    await billRes.fold(
      onSuccess: (bill) async {
        final now = DateTime.now().toUtc();
        final billingMonth = DateTime.utc(now.year, now.month, 1);
        final dueDate = DateTime.utc(now.year, now.month, dueDay);
        await ref.read(billInstancesRepositoryProvider).createBillInstance(
              flatId: flatId,
              recurringBillId: bill.id,
              billingMonth: billingMonth,
              expectedAmount: bill.expectedAmount,
              dueDate: dueDate,
            );
        ref.invalidate(flatRecurringBillsProvider(flatId));
        ref.invalidate(flatBillInstancesProvider(flatId));
        ref.invalidate(flatDashboardProvider(flatId));
      },
      onFailure: (f) async {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(f.userMessage)),
          );
        }
      },
    );
  }

  Future<void> _markPaid(
    BuildContext context,
    WidgetRef ref,
    BillInstance instance,
  ) async {
    final res =
        await ref.read(billInstancesRepositoryProvider).markPaidWithExpense(
              instanceId: instance.id,
              actualAmount: instance.expectedAmount,
            );

    res.fold(
      onSuccess: (_) {
        ref.invalidate(flatBillInstancesProvider(flatId));
        ref.invalidate(flatDashboardProvider(flatId));
        ref.invalidate(outstandingBalancesForFlatProvider(flatId));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bill drafted & split for approval.'),
            ),
          );
        }
      },
      onFailure: (f) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(f.userMessage)),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billsAsync = ref.watch(flatRecurringBillsProvider(flatId));
    final instancesAsync = ref.watch(flatBillInstancesProvider(flatId));

    return AppScaffold(
      flatId: flatId,
      currentTab: AppNavTab.shared,
      body: instancesAsync.when(
        loading: () => const AppLoadingState(itemCount: 3),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load utility bills.';
          return AppErrorState(
            message: msg,
            onRetry: () {
              ref.invalidate(flatRecurringBillsProvider(flatId));
              ref.invalidate(flatBillInstancesProvider(flatId));
            },
          );
        },
        data: (instances) {
          final bills = billsAsync.value ?? const <RecurringBill>[];
          final billById = {for (final b in bills) b.id: b};

          final paidInstances = instances
              .where((i) => i.status == BillInstanceStatus.paid)
              .toList();

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(flatRecurringBillsProvider(flatId));
              ref.invalidate(flatBillInstancesProvider(flatId));
            },
            child: ListView(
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Monthly Bills & Rent',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Recurring bills generate drafts for approval — never auto-charged',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 22),
                      color: AppColors.primary,
                      tooltip: 'Add Utility',
                      onPressed: () => _showCreateUtilityDialog(context, ref),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (instances.isEmpty && bills.isEmpty)
                  AppEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No recurring bills configured',
                    subtitle:
                        'Add Rent, Electricity, or Wi-Fi to generate monthly drafts.',
                    actionLabel: '+ Add Bill',
                    onAction: () => _showCreateUtilityDialog(context, ref),
                  )
                else
                  ...instances.map((instance) {
                    final bill = billById[instance.recurringBillId];
                    final cat = bill?.category ?? BillCategory.other;
                    final (icon, iconFg, iconBg) = _categoryStyle(cat);
                    final isPaid = instance.status == BillInstanceStatus.paid;
                    final isOverdue =
                        instance.status == BillInstanceStatus.overdue;

                    final leftActionLabel = switch (cat) {
                      BillCategory.rent => 'Manage',
                      BillCategory.electricity => 'Meter Entry',
                      _ => 'Configure',
                    };

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: iconBg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(icon, size: 20, color: iconFg),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        bill?.name ?? 'Utility Bill',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Due Day ${bill?.dueDay ?? instance.dueDate.day} · equal split',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textMutedOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      AppFormatters.inr(
                                        instance.actualAmount ??
                                            instance.expectedAmount,
                                      ),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimaryOf(context),
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    AppStatusText(
                                      label: isPaid
                                          ? 'Paid'
                                          : isOverdue
                                              ? 'Overdue'
                                              : 'Pending',
                                      kind: isPaid
                                          ? AppStatusKind.paid
                                          : isOverdue
                                              ? AppStatusKind.disputed
                                              : AppStatusKind.pending,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: AppButton(
                                    label: leftActionLabel,
                                    variant: AppButtonVariant.secondary,
                                    height: 40,
                                    onPressed: () =>
                                        _showCreateUtilityDialog(context, ref),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: AppButton(
                                    label: 'Draft Bill',
                                    height: 40,
                                    onPressed: isPaid
                                        ? null
                                        : () => _markPaid(context, ref, instance),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 4),
                // Payment History Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payment History',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      if (paidInstances.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ...paidInstances.indexed.map((entry) {
                          final idx = entry.$1;
                          final inst = entry.$2;
                          final bill = billById[inst.recurringBillId];
                          return Column(
                            children: [
                              if (idx > 0) const Divider(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${(bill?.category.dbValue ?? 'BILL')} · ${inst.billingMonth.year}-${inst.billingMonth.month.toString().padLeft(2, '0')}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimaryOf(
                                                context),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Due ${AppFormatters.isoDate(inst.dueDate)}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color:
                                                AppColors.textMutedOf(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        AppFormatters.inr(
                                          inst.actualAmount ??
                                              inst.expectedAmount,
                                        ),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const AppStatusText(
                                        label: 'Paid',
                                        kind: AppStatusKind.paid,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          );
                        }),
                      ],
                    ],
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
