import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/expense_draft_models.dart';
import '../domain/expense_models.dart';
import 'expense_drafts_providers.dart';
import 'expenses_providers.dart';

/// Reference Pages 31, 33, 34: Shared Flat Ledger with search, category dropdown,
/// and status filter chips.
class SharedLedgerScreen extends ConsumerStatefulWidget {
  const SharedLedgerScreen({
    super.key,
    required this.flatId,
  });

  final String flatId;

  @override
  ConsumerState<SharedLedgerScreen> createState() => _SharedLedgerScreenState();
}

class _SharedLedgerScreenState extends ConsumerState<SharedLedgerScreen> {
  final _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _selectedStatus = 'All';

  static const List<String> _categoryOptions = [
    'All',
    'Groceries',
    'Vegetables',
    'Food and Ordering',
    'Household Items',
    'Cleaning',
    'Maintenance',
    'Transportation',
    'Entertainment',
    'Miscellaneous',
    'Rent',
    'Electricity',
    'Wi-Fi',
  ];

  static const List<String> _statusOptions = [
    'All',
    'Approved',
    'Pending',
    'Disputed',
    'Cancelled',
    'Drafts',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(flatExpensesProvider(widget.flatId));
    final draftsAsync = ref.watch(flatExpenseDraftsProvider(widget.flatId));
    final members =
        ref.watch(flatMembersProvider(widget.flatId)).value ?? const <FlatMember>[];

    return AppScaffold(
      flatId: widget.flatId,
      currentTab: AppNavTab.shared,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(flatExpensesProvider(widget.flatId));
          ref.invalidate(flatExpenseDraftsProvider(widget.flatId));
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            14,
            AppSpacing.pageHorizontal,
            24,
          ),
          children: [
            Text(
              'Shared Flat Ledger',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Audit-verified flat expenses · Separate from Personal Loans',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMutedOf(context),
              ),
            ),
            const SizedBox(height: 12),

            // Action Buttons Row
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Approval Queue',
                    variant: AppButtonVariant.secondary,
                    height: 42,
                    onPressed: () =>
                        context.push('/flats/${widget.flatId}/approvals'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: '+ Add Expense',
                    height: 42,
                    onPressed: () =>
                        context.push('/flats/${widget.flatId}/expenses/new'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Search + Category Dropdown
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 42,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search expenses...',
                        prefixIcon: Icon(
                          Icons.search,
                          size: 18,
                          color: AppColors.textHint,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceOf(context),
                      borderRadius: AppRadius.input,
                      border: Border.all(color: AppColors.borderOf(context)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          size: 18,
                          color: AppColors.textSecondaryOf(context),
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textPrimaryOf(context),
                        ),
                        items: _categoryOptions
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCategory = val);
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Status Filter Chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _statusOptions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final status = _statusOptions[index];
                  return AppFilterChip(
                    label: status,
                    selected: _selectedStatus == status,
                    onTap: () => setState(() => _selectedStatus = status),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // Ledger Items List
            expensesAsync.when(
              loading: () => const AppLoadingState(itemCount: 4),
              error: (err, _) => AppErrorState(
                message: 'Could not load shared expenses.',
                onRetry: () => ref.invalidate(flatExpensesProvider(widget.flatId)),
              ),
              data: (expenses) {
                final drafts = draftsAsync.value ?? const <ExpenseDraft>[];
                final items = _buildFilteredItems(expenses, drafts, members);

                if (items.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'No matching expenses',
                    subtitle:
                        'Add a shared flat expense or adjust your search and filters.',
                    actionLabel: '+ Add Expense',
                    onAction: () =>
                        context.push('/flats/${widget.flatId}/expenses/new'),
                  );
                }

                return AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Column(
                    children: items.indexed.map((entry) {
                      final idx = entry.$1;
                      final item = entry.$2;
                      return Column(
                        children: [
                          if (idx > 0) const Divider(height: 1),
                          InkWell(
                            onTap: () {
                              if (item.isDraft) {
                                context.push('/flats/${widget.flatId}/approvals');
                              } else if (item.expense != null) {
                                _showExpenseActionSheet(
                                  context,
                                  item.expense!,
                                  members,
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceVariantOf(context),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.account_balance_wallet_outlined,
                                      size: 18,
                                      color: AppColors.textSecondaryOf(context),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimaryOf(
                                                context),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${item.payerName} · ${AppFormatters.isoDate(item.date)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textMutedOf(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        AppFormatters.inrPaise(item.amountPaise),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          decoration: item.statusLabel == 'Cancelled'
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: item.statusLabel == 'Cancelled'
                                              ? AppColors.textMutedOf(context)
                                              : AppColors.textPrimaryOf(context),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      AppStatusText(
                                        label: item.statusLabel,
                                        kind: item.statusKind,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.chevron_right,
                                    size: 16,
                                    color: AppColors.textHint,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<_LedgerRowItem> _buildFilteredItems(
    List<Expense> expenses,
    List<ExpenseDraft> drafts,
    List<FlatMember> members,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    final rows = <_LedgerRowItem>[];

    for (final e in expenses) {
      final isCancelled = e.status.isCancelled;
      rows.add(_LedgerRowItem(
        title: e.description,
        payerName: _resolveMember(e.payerMemberId ?? e.createdBy, members),
        date: e.occurredAt,
        amountPaise: e.amount.paise,
        categoryLabel: _categoryToLabel(e.category),
        statusLabel: isCancelled ? 'Cancelled' : 'Approved',
        statusKind: isCancelled ? AppStatusKind.cancelled : AppStatusKind.approved,
        isDraft: false,
        expense: e,
      ));
    }

    for (final d in drafts) {
      if (d.status == ExpenseDraftStatus.approved) continue;
      final (label, kind) = switch (d.status) {
        ExpenseDraftStatus.rejected => ('Disputed', AppStatusKind.disputed),
        ExpenseDraftStatus.edited => ('Partial', AppStatusKind.partial),
        ExpenseDraftStatus.draft => ('Draft', AppStatusKind.draft),
        ExpenseDraftStatus.reviewRequired => ('Pending', AppStatusKind.pending),
        ExpenseDraftStatus.duplicate => ('Duplicate', AppStatusKind.cancelled),
        ExpenseDraftStatus.approved => ('Approved', AppStatusKind.approved),
      };
      rows.add(_LedgerRowItem(
        title: d.description,
        payerName: _resolveMember(d.payerMemberId ?? d.createdBy, members),
        date: d.occurredAt,
        amountPaise: d.amount.paise,
        categoryLabel: _categoryToLabel(d.category),
        statusLabel: label,
        statusKind: kind,
        isDraft: true,
      ));
    }

    rows.sort((a, b) => b.date.compareTo(a.date));

    return rows.where((r) {
      if (query.isNotEmpty &&
          !r.title.toLowerCase().contains(query) &&
          !r.payerName.toLowerCase().contains(query)) {
        return false;
      }
      if (_selectedCategory != 'All' &&
          r.categoryLabel.toLowerCase() != _selectedCategory.toLowerCase()) {
        return false;
      }
      if (_selectedStatus != 'All') {
        if (_selectedStatus == 'Drafts' && r.statusLabel != 'Draft') {
          return false;
        }
        if (_selectedStatus != 'Drafts' &&
            r.statusLabel != _selectedStatus &&
            !(_selectedStatus == 'Pending' && r.statusLabel == 'Partial')) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  String _resolveMember(String id, List<FlatMember> members) {
    for (final m in members) {
      if (m.id == id || m.userId == id) return m.fullName.split(' ').first;
    }
    return 'Flatmate';
  }

  Future<void> _showExpenseActionSheet(
    BuildContext context,
    Expense expense,
    List<FlatMember> members,
  ) async {
    final currentUserId = ref.read(authStateStreamProvider).value?.id;
    final currentMember = members
        .where((m) => m.userId == currentUserId && m.status.isActive)
        .firstOrNull;
    final canCancel = expense.status.isActive &&
        currentMember != null &&
        (currentMember.role.isOwner || currentMember.role.isAdmin);

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                expense.description,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(sheetCtx),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${AppFormatters.inrPaise(expense.amount.paise)} · ${_categoryToLabel(expense.category)} · ${expense.status.dbValue}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMutedOf(sheetCtx),
                ),
              ),
              if (expense.status.isCancelled &&
                  expense.cancellationReason != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Reason: ${expense.cancellationReason}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.error,
                  ),
                ),
              ],
              if (canCancel) ...[
                const SizedBox(height: 16),
                AppButton(
                  label: 'Cancel Transaction',
                  icon: Icons.cancel_outlined,
                  variant: AppButtonVariant.destructive,
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _confirmCancelExpense(expense);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancelExpense(Expense expense) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Cancel Transaction'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This action cannot be undone. Financial history will remain preserved.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g., Duplicate entry or wrong flat',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Cancel Transaction'),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    Future<void>.delayed(const Duration(milliseconds: 300), reasonCtrl.dispose);

    if (confirmed != true || !mounted) return;
    final ok = await ref
        .read(expensesControllerProvider.notifier)
        .cancelExpense(
          flatId: widget.flatId,
          expenseId: expense.id,
          reason: reason.isEmpty ? null : reason,
        );
    if (!mounted) return;
    final err = ref.read(expensesControllerProvider).failure;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Transaction cancelled and balances recalculated.'
              : (err?.userMessage ?? 'Unable to cancel transaction.'),
        ),
      ),
    );
  }

  String _categoryToLabel(ExpenseCategory cat) {
    switch (cat) {
      case ExpenseCategory.rent:
        return 'Rent';
      case ExpenseCategory.electricity:
        return 'Electricity';
      case ExpenseCategory.wifi:
        return 'Wi-Fi';
      case ExpenseCategory.groceries:
        return 'Groceries';
      case ExpenseCategory.food:
        return 'Food and Ordering';
      case ExpenseCategory.transport:
        return 'Transportation';
      case ExpenseCategory.household:
        return 'Household Items';
      case ExpenseCategory.water:
      case ExpenseCategory.gas:
        return 'Maintenance';
      case ExpenseCategory.other:
        return 'Miscellaneous';
    }
  }
}

class _LedgerRowItem {
  const _LedgerRowItem({
    required this.title,
    required this.payerName,
    required this.date,
    required this.amountPaise,
    required this.categoryLabel,
    required this.statusLabel,
    required this.statusKind,
    required this.isDraft,
    this.expense,
  });

  final String title;
  final String payerName;
  final DateTime date;
  final int amountPaise;
  final String categoryLabel;
  final String statusLabel;
  final AppStatusKind statusKind;
  final bool isDraft;
  final Expense? expense;
}
