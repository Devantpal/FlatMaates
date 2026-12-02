import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../expense_detection/providers/expense_detection_providers.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import '../domain/expense_draft_models.dart';
import 'expense_drafts_providers.dart';
import 'expenses_providers.dart';

/// Reference Pages 29 & 32: Add Expense screen with New Shared Expense form
/// and Split Method member checklist.
class CreateExpenseScreen extends ConsumerStatefulWidget {
  const CreateExpenseScreen({
    super.key,
    required this.flatId,
    this.initialTitle,
    this.initialAmountPaise,
    this.initialNotes,
    this.initialDate,
    this.detectedCandidateId,
  });

  final String flatId;
  final String? initialTitle;
  final int? initialAmountPaise;
  final String? initialNotes;
  final DateTime? initialDate;
  final String? detectedCandidateId;

  @override
  ConsumerState<CreateExpenseScreen> createState() =>
      _CreateExpenseScreenState();
}

class _CreateExpenseScreenState extends ConsumerState<CreateExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialTitle != null && widget.initialTitle!.isNotEmpty) {
      _descCtrl.text = widget.initialTitle!;
    }
    if (widget.initialAmountPaise != null && widget.initialAmountPaise! > 0) {
      final paise = widget.initialAmountPaise!;
      final rupees = paise ~/ 100;
      final rem = paise % 100;
      _amountCtrl.text =
          rem == 0 ? '$rupees' : '$rupees.${rem.toString().padLeft(2, '0')}';
    }
    if (widget.initialNotes != null && widget.initialNotes!.isNotEmpty) {
      _notesCtrl.text = widget.initialNotes!;
    }
    if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!.toLocal();
    }
  }

  ExpenseCategory _category = ExpenseCategory.groceries;
  String _method = 'UPI';
  DateTime _selectedDate = DateTime.now();
  String _splitMethod = 'Equal';
  String? _payerMemberId;
  final Set<String> _selectedMemberIds = {};
  bool _initializedMembers = false;
  bool _submitting = false;
  String? _errorMessage;

  static const List<String> _methods = ['UPI', 'Cash', 'Bank Transfer', 'Card'];
  static const List<String> _splitMethods = [
    'Equal',
    'Selected',
    'Custom ₹',
    'Percent %',
  ];

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  int _previewSharePaise() {
    final parsed = Money.tryParseInr(_amountCtrl.text.trim());
    if (parsed == null || _selectedMemberIds.isEmpty) return 0;
    return parsed.paise ~/ _selectedMemberIds.length;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveDraft() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = Money.tryParseInr(_amountCtrl.text.trim());
    if (parsed == null || !parsed.isPositive) {
      setState(() => _errorMessage = 'Enter a valid amount greater than zero.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final created = await ref
        .read(expenseDraftsControllerProvider.notifier)
        .createDraft(
          flatId: widget.flatId,
          payerMemberId: _payerMemberId,
          amount: parsed,
          description: _descCtrl.text.trim(),
          category: _category,
          draftSource: ExpenseDraftSource.manual,
          occurredAt: _selectedDate.toUtc(),
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (created != null) {
      ref.invalidate(flatDashboardProvider(widget.flatId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense saved as draft.')),
      );
      Navigator.of(context).maybePop();
    } else {
      final failure = ref.read(expenseDraftsControllerProvider).failure;
      setState(() {
        _errorMessage = failure?.userMessage ?? 'Failed to save draft.';
      });
    }
  }

  Future<void> _submit(List<FlatMember> activeMembers) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_payerMemberId == null || _selectedMemberIds.isEmpty) {
      setState(() {
        _errorMessage = 'Select a payer and at least one member to split with.';
      });
      return;
    }

    final parsed = Money.tryParseInr(_amountCtrl.text.trim());
    if (parsed == null || !parsed.isPositive) {
      setState(() {
        _errorMessage = 'Enter a valid amount greater than zero.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final res =
        await ref.read(expensesRepositoryProvider).createManualExpenseEqualSplit(
              flatId: widget.flatId,
              amount: parsed,
              description: _descCtrl.text.trim(),
              category: _category,
              payerMemberId: _payerMemberId!,
              splitMemberIds: _selectedMemberIds.toList(),
            );

    if (!mounted) return;

    res.fold(
      onSuccess: (expense) {
        setState(() => _submitting = false);
        if (widget.detectedCandidateId != null) {
          ref
              .read(expenseDetectionControllerProvider.notifier)
              .markApproved(widget.detectedCandidateId!);
        }
        ref.invalidate(flatDashboardProvider(widget.flatId));
        ref.invalidate(flatExpensesProvider(widget.flatId));
        ref.invalidate(outstandingBalancesForFlatProvider(widget.flatId));
        final perMember = Money.fromPaise(
          expense.amount.paise ~/ _selectedMemberIds.length,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Expense added: ${expense.amount.formatInr()} (${perMember.formatInr()} per member)',
            ),
          ),
        );
        Navigator.of(context).maybePop();
      },
      onFailure: (f) {
        setState(() {
          _submitting = false;
          _errorMessage = f.userMessage;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(flatMembersProvider(widget.flatId));
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Add Expense',
      showBack: true,
      currentTab: AppNavTab.shared,
      body: membersAsync.when(
        loading: () => const AppLoadingState(itemCount: 3),
        error: (err, _) => AppErrorState(
          message: 'Could not load flat members.',
          onRetry: () => ref.invalidate(flatMembersProvider(widget.flatId)),
        ),
        data: (members) {
          final activeMembers =
              members.where((m) => m.status == MembershipStatus.active).toList();
          if (!_initializedMembers && activeMembers.isNotEmpty) {
            _initializedMembers = true;
            _selectedMemberIds.addAll(activeMembers.map((m) => m.id));
            final selfMember = activeMembers.where(
              (m) => m.userId == currentUserId,
            );
            _payerMemberId = selfMember.isNotEmpty
                ? selfMember.first.id
                : activeMembers.first.id;
          }

          final perMemberPaise = _previewSharePaise();

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                14,
                AppSpacing.pageHorizontal,
                24,
              ),
              children: [
                Text(
                  'New Shared Expense',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Only selected participating members are charged',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
                const SizedBox(height: 14),
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorSurface,
                      borderRadius: AppRadius.input,
                      border: Border.all(color: AppColors.errorBorder),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Main Expense Form Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FieldLabel('Amount (INR)'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                        decoration: InputDecoration(
                          hintText: '0',
                          filled: true,
                          fillColor: AppColors.surfaceVariantOf(context),
                          border: OutlineInputBorder(
                            borderRadius: AppRadius.input,
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppRadius.input,
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                        validator: (v) {
                          final m = Money.tryParseInr((v ?? '').trim());
                          if (m == null || !m.isPositive) {
                            return 'Enter amount > 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _FieldLabel('Title'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _descCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'e.g., BigBasket Groceries',
                        ),
                        validator: (v) {
                          if ((v ?? '').trim().length < 2) {
                            return 'Enter at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FieldLabel('Paid By'),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: _payerMemberId,
                                  isExpanded: true,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration: const InputDecoration(),
                                  items: activeMembers
                                      .map(
                                        (m) => DropdownMenuItem(
                                          value: m.id,
                                          child: Text(
                                            m.userId == currentUserId
                                                ? '${m.fullName.split(' ').first} (You)'
                                                : m.fullName.split(' ').first,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _payerMemberId = v),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FieldLabel('Date'),
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: _pickDate,
                                  borderRadius: AppRadius.input,
                                  child: Container(
                                    height: 44,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceOf(context),
                                      borderRadius: AppRadius.input,
                                      border: Border.all(
                                        color: AppColors.borderOf(context),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          AppFormatters.dmyDate(_selectedDate),
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textPrimaryOf(
                                                context),
                                          ),
                                        ),
                                        Icon(
                                          Icons.calendar_today_outlined,
                                          size: 15,
                                          color:
                                              AppColors.textMutedOf(context),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FieldLabel('Category'),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<ExpenseCategory>(
                                  initialValue: _category,
                                  isExpanded: true,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration: const InputDecoration(),
                                  items: ExpenseCategory.values
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(
                                            _categoryLabel(c),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _category = v);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FieldLabel('Method'),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: _method,
                                  isExpanded: true,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration: const InputDecoration(),
                                  items: _methods
                                      .map(
                                        (m) => DropdownMenuItem(
                                          value: m,
                                          child: Text(m),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _method = v);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Receipt attachment ready — select image/PDF on supported devices.',
                              ),
                            ),
                          );
                        },
                        borderRadius: AppRadius.input,
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            borderRadius: AppRadius.input,
                            border: Border.all(
                              color: AppColors.borderOf(context),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Attach receipt image or PDF',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMutedOf(context),
                                ),
                              ),
                              Icon(
                                Icons.upload_outlined,
                                size: 17,
                                color: AppColors.textMutedOf(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 2,
                        style: const TextStyle(fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'Notes for flatmates..',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Split Method Card (Reference Page 32)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Split Method',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() {
                              _selectedMemberIds
                                ..clear()
                                ..addAll(activeMembers.map((m) => m.id));
                            }),
                            child: const Text(
                              'All',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '·',
                              style: TextStyle(
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() {
                              _selectedMemberIds
                                ..clear()
                                ..addAll(activeMembers.map((m) => m.id));
                            }),
                            child: const Text(
                              'Active Only',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _splitMethods.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final method = _splitMethods[index];
                            return AppFilterChip(
                              label: method,
                              selected: _splitMethod == method,
                              onTap: () =>
                                  setState(() => _splitMethod = method),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...activeMembers.map((member) {
                        final selected =
                            _selectedMemberIds.contains(member.id);
                        return InkWell(
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedMemberIds.remove(member.id);
                              } else {
                                _selectedMemberIds.add(member.id);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: Checkbox(
                                    value: selected,
                                    activeColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    onChanged: (val) {
                                      setState(() {
                                        if (val == true) {
                                          _selectedMemberIds.add(member.id);
                                        } else {
                                          _selectedMemberIds.remove(member.id);
                                        }
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                AppAvatar(
                                  name: member.fullName,
                                  avatarUrl: member.avatarUrl,
                                  size: 32,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        member.fullName.split(' ').first,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                      Text(
                                        'Active',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMutedOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  selected
                                      ? AppFormatters.inrPaise(perMemberPaise)
                                      : '—',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimaryOf(context),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Bottom Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Save Draft',
                        variant: AppButtonVariant.secondary,
                        isLoading: _submitting,
                        onPressed: _submitting ? null : _saveDraft,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Submit Expense',
                        isLoading: _submitting,
                        onPressed:
                            _submitting ? null : () => _submit(activeMembers),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _categoryLabel(ExpenseCategory cat) {
    switch (cat) {
      case ExpenseCategory.rent:
        return 'Rent';
      case ExpenseCategory.electricity:
        return 'Electricity';
      case ExpenseCategory.wifi:
        return 'Wi-Fi';
      case ExpenseCategory.water:
        return 'Water';
      case ExpenseCategory.gas:
        return 'Gas';
      case ExpenseCategory.groceries:
        return 'Groceries';
      case ExpenseCategory.food:
        return 'Food and Ordering';
      case ExpenseCategory.transport:
        return 'Transportation';
      case ExpenseCategory.household:
        return 'Household Items';
      case ExpenseCategory.other:
        return 'Miscellaneous';
    }
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondaryOf(context),
      ),
    );
  }
}
