import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../payments/domain/payment_event_models.dart';
import '../domain/settlement_models.dart';
import 'member_outstanding_balances_providers.dart';
import 'settlements_providers.dart';

class CreateSettlementScreen extends ConsumerStatefulWidget {
  const CreateSettlementScreen({
    required this.flatId,
    this.initialToMemberId,
    this.initialAmountPaise,
    super.key,
  });

  final String flatId;
  final String? initialToMemberId;
  final int? initialAmountPaise;

  @override
  ConsumerState<CreateSettlementScreen> createState() =>
      _CreateSettlementScreenState();
}

class _CreateSettlementScreenState
    extends ConsumerState<CreateSettlementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  final _noteController = TextEditingController();

  String? _fromMemberId;
  String? _toMemberId;
  PaymentMethod _paymentMethod = PaymentMethod.upi;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _toMemberId = widget.initialToMemberId;
    if (widget.initialAmountPaise != null && widget.initialAmountPaise! > 0) {
      final paise = widget.initialAmountPaise!;
      final rupees = paise ~/ 100;
      final rem = paise % 100;
      _amountController.text =
          rem == 0 ? '$rupees' : '$rupees.${rem.toString().padLeft(2, '0')}';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Parses an INR decimal string strictly into integer paise without `double`.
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

  Future<void> _submit({
    required String? fromMemberId,
    required String? toMemberId,
    required int? maxRepayablePaise,
  }) async {
    setState(() => _localError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final paise = parseAmountToPaise(_amountController.text);
    if (paise == null || paise <= 0) {
      setState(() => _localError = 'Enter a valid amount greater than zero.');
      return;
    }

    if (fromMemberId == null || toMemberId == null) {
      setState(() => _localError = 'Select both sender and recipient.');
      return;
    }

    if (fromMemberId == toMemberId) {
      setState(
        () => _localError = 'Sender and recipient must be different members.',
      );
      return;
    }

    if (maxRepayablePaise != null &&
        maxRepayablePaise > 0 &&
        paise > maxRepayablePaise) {
      setState(
        () => _localError =
            'Amount cannot exceed outstanding debt (${Money.fromPaise(maxRepayablePaise).formatInr()}).',
      );
      return;
    }

    final check = SettlementValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amount: Money.fromPaise(paise),
      reference: _referenceController.text.trim().isEmpty
          ? null
          : _referenceController.text.trim(),
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );
    if (check.isFailure) {
      setState(() => _localError = check.failureOrNull!.userMessage);
      return;
    }

    final created =
        await ref.read(settlementsControllerProvider.notifier).createSettlement(
              flatId: widget.flatId,
              fromMemberId: fromMemberId,
              toMemberId: toMemberId,
              amount: Money.fromPaise(paise),
              paymentMethod: _paymentMethod,
              reference: _referenceController.text,
              note: _noteController.text,
            );
    if (created != null && mounted) {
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
    final balances =
        ref.watch(outstandingBalancesForFlatProvider(widget.flatId)).value ??
            const [];
    final actionState = ref.watch(settlementsControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Record Settlement')),
      body: membersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(
            err is AppFailure ? err.userMessage : 'Unable to load members.',
          ),
        ),
        data: (members) {
          final activeMembers =
              members.where((m) => m.status.isActive).toList();
          final currentMember = activeMembers
              .where((m) => m.userId == currentUserId)
              .firstOrNull;

          if (currentMember == null) {
            return const Center(
              child: Text('Only active flat members can record settlements.'),
            );
          }

          final isAdminOrOwner = currentMember.role == FlatRole.owner ||
              currentMember.role == FlatRole.admin;
          final effectiveFromId = isAdminOrOwner
              ? (_fromMemberId ?? currentMember.id)
              : currentMember.id;

          final recipients =
              activeMembers.where((m) => m.id != effectiveFromId).toList();
          final effectiveToId =
              recipients.any((m) => m.id == _toMemberId)
                  ? _toMemberId
                  : (recipients.isNotEmpty ? recipients.first.id : null);

          final senderBal = balances
              .where((b) => b.memberId == effectiveFromId)
              .firstOrNull;
          final recipientBal = effectiveToId == null
              ? null
              : balances.where((b) => b.memberId == effectiveToId).firstOrNull;

          int? maxRepayablePaise;
          if (senderBal != null &&
              senderBal.owes &&
              recipientBal != null &&
              recipientBal.isOwed) {
            final owed = -senderBal.outstandingBalancePaise;
            final receivable = recipientBal.outstandingBalancePaise;
            maxRepayablePaise = owed < receivable ? owed : receivable;
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (isAdminOrOwner)
                  DropdownButtonFormField<String>(
                    initialValue: effectiveFromId,
                    decoration: const InputDecoration(labelText: 'From Member'),
                    items: activeMembers
                        .map(
                          (m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(
                              m.fullName.trim().isEmpty
                                  ? 'FlatMaates Member'
                                  : m.fullName,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() {
                      _fromMemberId = val;
                      if (_toMemberId == val) _toMemberId = null;
                    }),
                  )
                else
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'From Member'),
                    child: Text('${currentMember.fullName} (You)'),
                  ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: effectiveToId,
                  decoration: const InputDecoration(labelText: 'To Member'),
                  items: recipients
                      .map(
                        (m) => DropdownMenuItem(
                          value: m.id,
                          child: Text(
                            m.fullName.trim().isEmpty
                                ? 'FlatMaates Member'
                                : m.fullName,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _toMemberId = val),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amountController,
                  decoration: InputDecoration(
                    labelText: 'Amount (₹)',
                    helperText: maxRepayablePaise != null
                        ? 'Suggested max: ${Money.fromPaise(maxRepayablePaise).formatInr()}'
                        : null,
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (val) {
                    final parsed = parseAmountToPaise(val ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid amount greater than zero.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<PaymentMethod>(
                  initialValue: _paymentMethod,
                  decoration:
                      const InputDecoration(labelText: 'Payment Method'),
                  items: PaymentMethod.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m.dbValue),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _paymentMethod = val);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _referenceController,
                  decoration: const InputDecoration(
                    labelText: 'Reference (optional)',
                    hintText: 'e.g., UPI UTR',
                  ),
                  maxLength: 128,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                  ),
                  maxLength: 240,
                ),
                if (_localError != null || actionState.failure != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _localError ?? actionState.failure!.userMessage,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: actionState.isLoading || recipients.isEmpty
                      ? null
                      : () => _submit(
                            fromMemberId: effectiveFromId,
                            toMemberId: effectiveToId,
                            maxRepayablePaise: maxRepayablePaise,
                          ),
                  child: actionState.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Submit Settlement'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
