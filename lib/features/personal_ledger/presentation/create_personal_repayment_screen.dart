import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../statements/domain/canonical_statement_dto.dart';
import '../domain/personal_repayment.dart';
import '../providers/personal_repayments_providers.dart';

class CreatePersonalRepaymentScreen extends ConsumerStatefulWidget {
  const CreatePersonalRepaymentScreen({
    required this.flatId,
    required this.debtorMemberId,
    required this.creditorMemberId,
    required this.outstandingPaise,
    super.key,
  });

  final String flatId;
  final String debtorMemberId;
  final String creditorMemberId;
  final int outstandingPaise;

  @override
  ConsumerState<CreatePersonalRepaymentScreen> createState() =>
      _CreatePersonalRepaymentScreenState();
}

class _CreatePersonalRepaymentScreenState
    extends ConsumerState<CreatePersonalRepaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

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

  static String mapFailureMessage(AppFailure failure) {
    if (failure is NetworkError) {
      return 'Could not connect to the server. No repayment was recorded.';
    }
    if (failure is AuthorizationError || failure is AuthenticationError) {
      return 'You are not allowed to record this repayment.';
    }
    final devLower = failure.developerMessage.toLowerCase();
    if (devLower.contains('exceeds outstanding')) {
      return 'This repayment exceeds the current outstanding amount. The balance may have changed. Please refresh and try again.';
    }
    if (devLower.contains('active member')) {
      return 'This member is no longer active in the flat.';
    }
    return failure.userMessage;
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
    required String debtorName,
    required String creditorName,
  }) async {
    if (ref.read(personalRepaymentsControllerProvider).isSubmitting) return;
    setState(() => _localError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final paise = parseAmountToPaise(_amountController.text);
    if (paise == null || paise <= 0) {
      setState(() => _localError = 'Enter a valid amount greater than zero.');
      return;
    }
    if (paise > widget.outstandingPaise) {
      setState(
        () => _localError =
            'Repayment cannot exceed outstanding ${Money.fromPaise(widget.outstandingPaise).formatInr()}.',
      );
      return;
    }

    final desc = _descriptionController.text.trim();
    final validation = PersonalRepaymentValidators.validateCreate(
      fromMemberId: widget.debtorMemberId,
      toMemberId: widget.creditorMemberId,
      amountPaise: paise,
      description: desc.isEmpty ? null : desc,
      occurredAt: _occurredAt,
    );
    if (validation.isFailure) {
      setState(() => _localError = validation.failureOrNull!.userMessage);
      return;
    }

    final remainingPaise = widget.outstandingPaise - paise;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record repayment?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$debtorName pays $creditorName',
              style: Theme.of(ctx).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Text('Amount: ${Money.fromPaise(paise).formatInr()}'),
            Text(
              'Outstanding: ${Money.fromPaise(widget.outstandingPaise).formatInr()}',
            ),
            Text('Remaining: ${Money.fromPaise(remainingPaise).formatInr()}'),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Description: $desc'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Record Repayment'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final created = await ref
        .read(personalRepaymentsControllerProvider.notifier)
        .createRepayment(
          flatId: widget.flatId,
          fromMemberId: widget.debtorMemberId,
          toMemberId: widget.creditorMemberId,
          amountPaise: paise,
          description: desc.isEmpty ? null : desc,
          occurredAt: _occurredAt,
        );

    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Repayment of ${created.amount.formatInr()} recorded successfully.',
          ),
        ),
      );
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
    final actionState = ref.watch(personalRepaymentsControllerProvider);
    final members = membersAsync.value ?? const <FlatMember>[];

    String nameOf(String id) {
      final m = members.where((x) => x.id == id).firstOrNull;
      if (m != null && m.fullName.trim().isNotEmpty) {
        return m.fullName.trim();
      }
      return 'FlatMaates Member';
    }

    final debtorName = nameOf(widget.debtorMemberId);
    final creditorName = nameOf(widget.creditorMemberId);
    final outstandingFormatted =
        Money.fromPaise(widget.outstandingPaise).formatInr();
    final parsedPreviewPaise = parseAmountToPaise(_amountController.text);
    final errorMessage = _localError ??
        (actionState.failure != null
            ? mapFailureMessage(actionState.failure!)
            : null);

    return Scaffold(
      appBar: AppBar(title: const Text('Record Repayment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Semantics(
              label:
                  '$debtorName pays $creditorName. Outstanding $outstandingFormatted.',
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        debtorName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      const Icon(Icons.arrow_downward, size: 20),
                      const SizedBox(height: 4),
                      Text(
                        parsedPreviewPaise != null && parsedPreviewPaise > 0
                            ? Money.fromPaise(parsedPreviewPaise).formatInr()
                            : 'Repayment Amount',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      const Icon(Icons.arrow_downward, size: 20),
                      const SizedBox(height: 4),
                      Text(
                        creditorName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Divider(height: 24),
                      Text(
                        'Outstanding: $outstandingFormatted',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount (INR)',
                hintText: '0.00',
                prefixText: '₹ ',
                helperText: 'Maximum: $outstandingFormatted',
              ),
              onChanged: (_) => setState(() {}),
              validator: (val) {
                final paise = parseAmountToPaise(val ?? '');
                if (paise == null || paise <= 0) {
                  return 'Enter a valid amount (max 2 decimal places).';
                }
                if (paise > widget.outstandingPaise) {
                  return 'Cannot exceed $outstandingFormatted.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Dinner repayment',
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Repayment Date'),
              subtitle: Text(
                StatementFormatters.formatTimestampUtc(_occurredAt),
              ),
              trailing: TextButton.icon(
                onPressed: actionState.isSubmitting ? null : _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: const Text('Change'),
              ),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  errorMessage,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: actionState.isSubmitting
                  ? null
                  : () => _submit(
                        debtorName: debtorName,
                        creditorName: creditorName,
                      ),
              child: actionState.isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Record Repayment'),
            ),
          ],
        ),
      ),
    );
  }
}
