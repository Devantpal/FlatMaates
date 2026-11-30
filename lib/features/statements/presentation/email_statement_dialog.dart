import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'statement_deliveries_provider.dart';

enum _EmailModalStep { confirm, sending, success, failure }

/// Polished Material 3 modal dialog guiding the user through:
/// Confirm -> Sending -> Accepted / Failure for a FINALIZED monthly statement.
class EmailStatementDialog extends ConsumerStatefulWidget {
  const EmailStatementDialog({
    required this.statementId,
    required this.monthLabel,
    required this.recipientEmail,
    super.key,
  });

  final String statementId;
  final String monthLabel;
  final String recipientEmail;

  @override
  ConsumerState<EmailStatementDialog> createState() =>
      _EmailStatementDialogState();
}

class _EmailStatementDialogState extends ConsumerState<EmailStatementDialog> {
  _EmailModalStep _step = _EmailModalStep.confirm;
  String? _errorMessage;

  Future<void> _send() async {
    if (_step == _EmailModalStep.sending) return;
    setState(() {
      _step = _EmailModalStep.sending;
      _errorMessage = null;
    });

    final result = await ref
        .read(statementDeliveriesControllerProvider.notifier)
        .sendStatementEmail(
          statementId: widget.statementId,
          recipientEmail: widget.recipientEmail,
          idempotencyKey:
              'email_${widget.statementId}_${DateTime.now().toUtc().millisecondsSinceEpoch}',
        );

    if (!mounted) return;
    if (result != null) {
      setState(() => _step = _EmailModalStep.success);
    } else {
      final failure = ref.read(statementDeliveriesControllerProvider).failure;
      setState(() {
        _step = _EmailModalStep.failure;
        _errorMessage =
            failure?.userMessage ?? 'Unable to send statement email.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSending = _step == _EmailModalStep.sending;
    return PopScope(
      canPop: !isSending,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: _buildTitle(context),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: _buildBody(context),
        ),
        actions: _buildActions(context),
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (_step) {
      _EmailModalStep.confirm => Row(
          children: [
            Icon(Icons.email_outlined, color: scheme.primary),
            const SizedBox(width: 10),
            const Expanded(child: Text('Email Statement')),
          ],
        ),
      _EmailModalStep.sending => Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: Text('Sending Statement')),
          ],
        ),
      _EmailModalStep.success => Row(
          children: [
            Icon(Icons.check_circle_outline, color: scheme.primary),
            const SizedBox(width: 10),
            const Expanded(child: Text('Statement Email Accepted')),
          ],
        ),
      _EmailModalStep.failure => Row(
          children: [
            Icon(Icons.error_outline, color: scheme.error),
            const SizedBox(width: 10),
            const Expanded(child: Text('Email Not Accepted')),
          ],
        ),
    };
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return switch (_step) {
      _EmailModalStep.confirm => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your finalized monthly statement will be sent to your verified account email.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            _InfoCard(
              children: [
                _InfoRow(label: 'Statement Month', value: widget.monthLabel),
                _InfoRow(label: 'Statement ID', value: widget.statementId),
                _InfoRow(
                  label: 'Verified Email',
                  value: widget.recipientEmail,
                ),
                const _AttachmentRow(label: 'PDF attachment'),
              ],
            ),
          ],
        ),
      _EmailModalStep.sending => const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StageLine(label: 'Preparing statement...', done: true),
            SizedBox(height: 8),
            _StageLine(label: 'Generating PDF...', done: true),
            SizedBox(height: 8),
            _StageLine(label: 'Sending email...', done: false),
          ],
        ),
      _EmailModalStep.success => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your statement has been accepted for delivery.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            _InfoCard(
              children: [
                _InfoRow(
                  label: 'Recipient',
                  value: widget.recipientEmail,
                ),
                _InfoRow(label: 'Statement Month', value: widget.monthLabel),
                const _AttachmentRow(label: 'PDF attachment'),
              ],
            ),
          ],
        ),
      _EmailModalStep.failure => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorMessage ?? 'Unable to send statement email.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onErrorContainer,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'The statement was not successfully accepted for delivery.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
    };
  }

  List<Widget> _buildActions(BuildContext context) {
    return switch (_step) {
      _EmailModalStep.confirm => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: _send,
            icon: const Icon(Icons.send_outlined),
            label: const Text('Email Statement'),
          ),
        ],
      _EmailModalStep.sending => const [
          FilledButton(
            onPressed: null,
            child: Text('Sending...'),
          ),
        ],
      _EmailModalStep.success => [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      _EmailModalStep.failure => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: _send,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
    };
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentRow extends StatelessWidget {
  const _AttachmentRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(
            Icons.picture_as_pdf_outlined,
            size: 18,
            color: scheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _StageLine extends StatelessWidget {
  const _StageLine({required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        if (done)
          Icon(Icons.check_circle, size: 18, color: scheme.primary)
        else
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        const SizedBox(width: 10),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
