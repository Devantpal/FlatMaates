import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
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
import '../../expense_detection/providers/expense_detection_providers.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/personal_transaction.dart';
import '../providers/personal_transactions_providers.dart';

/// Reference Page 20: Personal Entry screen with 4-option segmented control
/// (`I Lent`, `I Borrowed`, `Partial Repay`, `Full Repay`).
class CreatePersonalTransactionScreen extends ConsumerStatefulWidget {
  const CreatePersonalTransactionScreen({
    required this.flatId,
    this.initialTitle,
    this.initialAmountPaise,
    this.initialNotes,
    this.initialEntryType,
    this.initialDate,
    this.detectedCandidateId,
    super.key,
  });

  final String flatId;
  final String? initialTitle;
  final int? initialAmountPaise;
  final String? initialNotes;
  final String? initialEntryType;
  final DateTime? initialDate;
  final String? detectedCandidateId;

  @override
  ConsumerState<CreatePersonalTransactionScreen> createState() =>
      _CreatePersonalTransactionScreenState();
}

class _CreatePersonalTransactionScreenState
    extends ConsumerState<CreatePersonalTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();

  String _entryType = 'I Lent';
  String _method = 'UPI';
  String? _selectedFlatmateId;
  late DateTime _occurredAt;
  String? _localError;

  static const List<String> _entryTypes = [
    'I Lent',
    'I Borrowed',
    'Partial Repay',
    'Full Repay',
  ];
  static const List<String> _methods = ['UPI', 'Cash', 'Bank Transfer'];

  @override
  void initState() {
    super.initState();
    _occurredAt = (widget.initialDate ?? DateTime.now()).toUtc();
    if (widget.initialTitle != null && widget.initialTitle!.isNotEmpty) {
      _titleController.text = widget.initialTitle!;
    }
    if (widget.initialAmountPaise != null && widget.initialAmountPaise! > 0) {
      final paise = widget.initialAmountPaise!;
      final rupees = paise ~/ 100;
      final rem = paise % 100;
      _amountController.text =
          rem == 0 ? '$rupees' : '$rupees.${rem.toString().padLeft(2, '0')}';
    }
    if (widget.initialNotes != null && widget.initialNotes!.isNotEmpty) {
      _noteController.text = widget.initialNotes!;
    }
    if (widget.initialEntryType != null &&
        _entryTypes.contains(widget.initialEntryType)) {
      _entryType = widget.initialEntryType!;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  static int? parseAmountToPaise(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(trimmed);
    if (match == null) return null;
    final rupees = int.tryParse(match.group(1)!);
    if (rupees == null) return null;
    final fracStr = (match.group(2) ?? '').padRight(2, '0');
    final remPaise = int.tryParse(fracStr) ?? 0;
    return rupees * 100 + remPaise;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt.toLocal(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _occurredAt = DateTime.utc(picked.year, picked.month, picked.day, 12, 0);
    });
  }

  Future<void> _submit({
    required String currentMemberId,
    required String? flatmateId,
  }) async {
    if (ref.read(personalTransactionsControllerProvider).isSubmitting) return;
    setState(() => _localError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final paise = parseAmountToPaise(_amountController.text);
    if (paise == null || paise <= 0) {
      setState(() => _localError = 'Enter a valid amount greater than zero.');
      return;
    }
    if (flatmateId == null) {
      setState(() => _localError = 'Select a flatmate.');
      return;
    }

    // Map direction based on entry type:
    // I Lent -> from currentMember to flatmate
    // I Borrowed -> from flatmate to currentMember
    final isIncoming = _entryType == 'I Borrowed';
    final fromMemberId = isIncoming ? flatmateId : currentMemberId;
    final toMemberId = isIncoming ? currentMemberId : flatmateId;

    final title = _titleController.text.trim();
    final note = _noteController.text.trim();
    final combinedDesc = [
      if (title.isNotEmpty) title,
      if (note.isNotEmpty) note,
    ].join(' — ');

    final validation = PersonalTransactionValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: paise,
      description: combinedDesc.isEmpty ? null : combinedDesc,
      occurredAt: _occurredAt,
    );
    if (validation.isFailure) {
      setState(() => _localError = validation.failureOrNull!.userMessage);
      return;
    }

    final created = await ref
        .read(personalTransactionsControllerProvider.notifier)
        .createTransaction(
          flatId: widget.flatId,
          fromMemberId: fromMemberId,
          toMemberId: toMemberId,
          amountPaise: paise,
          description: combinedDesc.isEmpty ? null : combinedDesc,
          occurredAt: _occurredAt,
        );

    if (created != null && mounted) {
      if (widget.detectedCandidateId != null) {
        await ref
            .read(expenseDetectionControllerProvider.notifier)
            .markApproved(widget.detectedCandidateId!);
      }
      if (!mounted) return;
      if (GoRouter.maybeOf(context) != null) {
        context.pop();
      } else {
        Navigator.of(context).maybePop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(flatMembersProvider(widget.flatId));
    final actionState = ref.watch(personalTransactionsControllerProvider);
    final currentUser = ref.watch(authStateStreamProvider).value ??
        ref.watch(authRepositoryProvider).getCurrentUser();
    final currentUserId = currentUser?.id;

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Personal Entry',
      showBack: true,
      currentTab: AppNavTab.personal,
      body: membersAsync.when(
        loading: () => const AppLoadingState(itemCount: 2),
        error: (err, _) => AppErrorState(
          message:
              err is AppFailure ? err.userMessage : 'Unable to load members.',
          onRetry: () => ref.invalidate(flatMembersProvider(widget.flatId)),
        ),
        data: (members) {
          final activeMembers =
              members.where((m) => m.status.isActive).toList(growable: false);
          final currentMember =
              activeMembers.where((m) => m.userId == currentUserId).firstOrNull;

          if (currentMember == null) {
            return const AppEmptyState(
              title: 'Member required',
              subtitle:
                  'Only active flat members can record personal transactions.',
            );
          }

          final flatmates = activeMembers
              .where((m) => m.id != currentMember.id)
              .toList(growable: false);
          final effectiveFlatmateId =
              flatmates.any((m) => m.id == _selectedFlatmateId)
                  ? _selectedFlatmateId
                  : (flatmates.isNotEmpty ? flatmates.first.id : null);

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
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _entryTypes.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final type = _entryTypes[index];
                            return AppFilterChip(
                              label: type,
                              selected: _entryType == type,
                              onTap: () => setState(() => _entryType = type),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Amount (INR)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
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
                          final paise = parseAmountToPaise(v ?? '');
                          if (paise == null || paise <= 0) {
                            return 'Enter amount > 0';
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
                                Text(
                                  'Flatmate',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondaryOf(context),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  initialValue: effectiveFlatmateId,
                                  isExpanded: true,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration: const InputDecoration(),
                                  items: flatmates
                                      .map(
                                        (m) => DropdownMenuItem(
                                          value: m.id,
                                          child: Text(
                                            m.fullName,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _selectedFlatmateId = v),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Method',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondaryOf(context),
                                  ),
                                ),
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
                      Text(
                        'Title',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _titleController,
                        style: const TextStyle(fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'e.g., Airport cab or concert ticket',
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickDate,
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
                                AppFormatters.dmyDate(_occurredAt),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: AppColors.textMutedOf(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _noteController,
                        maxLines: 2,
                        style: const TextStyle(fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'Optional note...',
                        ),
                      ),
                    ],
                  ),
                ),
                if (_localError != null || actionState.failure != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorSurface,
                      borderRadius: AppRadius.input,
                      border: Border.all(color: AppColors.errorBorder),
                    ),
                    child: Text(
                      _localError ?? actionState.failure!.userMessage,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                AppButton(
                  label: actionState.isSubmitting
                      ? 'Saving...'
                      : 'Save Personal Entry',
                  icon: Icons.handshake_outlined,
                  isLoading: actionState.isSubmitting,
                  onPressed: actionState.isSubmitting
                      ? null
                      : () => _submit(
                            currentMemberId: currentMember.id,
                            flatmateId: effectiveFlatmateId,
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
