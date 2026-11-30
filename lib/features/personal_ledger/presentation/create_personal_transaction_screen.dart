import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/presentation/members_providers.dart';
import '../../statements/domain/canonical_statement_dto.dart';
import '../domain/personal_transaction.dart';
import '../providers/personal_transactions_providers.dart';

class CreatePersonalTransactionScreen extends ConsumerStatefulWidget {
  const CreatePersonalTransactionScreen({required this.flatId, super.key});

  final String flatId;

  @override
  ConsumerState<CreatePersonalTransactionScreen> createState() =>
      _CreatePersonalTransactionScreenState();
}

class _CreatePersonalTransactionScreenState
    extends ConsumerState<CreatePersonalTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _fromMemberId;
  String? _toMemberId;
  late DateTime _occurredAt;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _occurredAt = DateTime.now().toUtc();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt.toLocal(),
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _occurredAt = DateTime.utc(picked.year, picked.month, picked.day, 12, 0);
    });
  }

  Future<void> _submit({
    required String? fromMemberId,
    required String? toMemberId,
    required String fromName,
    required String toName,
  }) async {
    if (ref.read(personalTransactionsControllerProvider).isSubmitting) return;
    setState(() => _localError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final paise = parseAmountToPaise(_amountController.text);
    if (paise == null || paise <= 0) {
      setState(() => _localError = 'Enter a valid amount greater than zero.');
      return;
    }
    if (fromMemberId == null || toMemberId == null) {
      setState(() => _localError = 'Select both sender and receiver.');
      return;
    }

    final desc = _descriptionController.text.trim();
    final validation = PersonalTransactionValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: paise,
      description: desc.isEmpty ? null : desc,
      occurredAt: _occurredAt,
    );
    if (validation.isFailure) {
      setState(() => _localError = validation.failureOrNull!.userMessage);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Personal Transaction'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('From: $fromName'),
            Text('To: $toName'),
            Text('Amount: ${Money.fromPaise(paise).formatInr()}'),
            Text('Date: ${StatementFormatters.formatTimestampUtc(_occurredAt)}'),
            if (desc.isNotEmpty) Text('Description: $desc'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Record Transaction'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final created = await ref
        .read(personalTransactionsControllerProvider.notifier)
        .createTransaction(
          flatId: widget.flatId,
          fromMemberId: fromMemberId,
          toMemberId: toMemberId,
          amountPaise: paise,
          description: desc.isEmpty ? null : desc,
          occurredAt: _occurredAt,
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
    final actionState = ref.watch(personalTransactionsControllerProvider);
    final currentUser = ref.watch(authStateStreamProvider).value ??
        ref.watch(authRepositoryProvider).getCurrentUser();
    final currentUserId = currentUser?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Record Personal Transaction')),
      body: membersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(
            err is AppFailure ? err.userMessage : 'Unable to load members.',
          ),
        ),
        data: (members) {
          final activeMembers =
              members.where((m) => m.status.isActive).toList(growable: false);
          final currentMember = activeMembers
              .where((m) => m.userId == currentUserId)
              .firstOrNull;

          if (currentMember == null) {
            return const Center(
              child: Text(
                'Only active flat members can record personal transactions.',
              ),
            );
          }

          final canSelectSender = currentMember.role.canManageMembers;
          final effectiveFromId = canSelectSender
              ? (_fromMemberId ?? currentMember.id)
              : currentMember.id;
          final recipients = activeMembers
              .where((m) => m.id != effectiveFromId)
              .toList(growable: false);
          final effectiveToId = recipients.any((m) => m.id == _toMemberId)
              ? _toMemberId
              : (recipients.isNotEmpty ? recipients.first.id : null);

          String nameOf(String? id) {
            final m = activeMembers.where((x) => x.id == id).firstOrNull;
            if (m != null && m.fullName.trim().isNotEmpty) {
              return m.fullName.trim();
            }
            return 'FlatMaates Member';
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (canSelectSender)
                  DropdownButtonFormField<String>(
                    initialValue: effectiveFromId,
                    decoration: const InputDecoration(labelText: 'From'),
                    items: activeMembers
                        .map(
                          (m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(nameOf(m.id)),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (val) => setState(() {
                      _fromMemberId = val;
                      if (_toMemberId == val) _toMemberId = null;
                    }),
                  )
                else
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'From'),
                    child: Text('${nameOf(currentMember.id)} (You)'),
                  ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: effectiveToId,
                  decoration: const InputDecoration(labelText: 'To'),
                  items: recipients
                      .map(
                        (m) => DropdownMenuItem(
                          value: m.id,
                          child: Text(nameOf(m.id)),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (val) => setState(() => _toMemberId = val),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount (INR)',
                    prefixText: '₹ ',
                  ),
                  validator: (v) {
                    final paise = parseAmountToPaise(v ?? '');
                    if (paise == null || paise <= 0) {
                      return 'Enter a valid amount greater than zero.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Transaction Date'),
                  subtitle: Text(
                    StatementFormatters.formatTimestampUtc(_occurredAt),
                  ),
                  trailing: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: const Text('Change'),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descriptionController,
                  maxLength: 240,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    hintText: 'e.g. Personal loan, Lunch, Movie ticket',
                  ),
                ),
                if (_localError != null || actionState.failure != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _localError ?? actionState.failure!.userMessage,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: actionState.isSubmitting
                      ? null
                      : () => _submit(
                            fromMemberId: effectiveFromId,
                            toMemberId: effectiveToId,
                            fromName: nameOf(effectiveFromId),
                            toName: nameOf(effectiveToId),
                          ),
                  child: Text(
                    actionState.isSubmitting
                        ? 'Recording...'
                        : 'Continue to Confirm',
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
