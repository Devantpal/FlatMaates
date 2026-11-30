import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../statements/domain/canonical_statement_dto.dart';
import '../domain/detected_notification_candidate.dart';
import '../providers/expense_detection_providers.dart';

class DetectedCandidatesScreen extends ConsumerWidget {
  const DetectedCandidatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidatesAsync = ref.watch(detectedCandidatesProvider);
    final actionState = ref.watch(expenseDetectionControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detected Candidates'),
        actions: [
          IconButton(
            tooltip: 'Sync local candidates',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(detectedCandidatesProvider),
          ),
        ],
      ),
      body: candidatesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load detected notification candidates.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(detectedCandidatesProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No notification candidates captured locally yet.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(detectedCandidatesProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final c = items[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'App: ${c.packageName}',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c.title.isEmpty ? 'Notification' : c.title,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (c.text.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(c.text),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          'Received: ${StatementFormatters.formatTimestampUtc(c.receivedAt)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Status: ${c.status.dbValue}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: c.status == DetectedCandidateStatus.ignored
                                ? Theme.of(context).colorScheme.outline
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        if (c.status.isDetected) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: actionState.isSubmitting
                                    ? null
                                    : () => ref
                                        .read(expenseDetectionControllerProvider
                                            .notifier)
                                        .markIgnored(c.id),
                                child: const Text('Ignore'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed: actionState.isSubmitting
                                    ? null
                                    : () => ref
                                        .read(expenseDetectionControllerProvider
                                            .notifier)
                                        .markReviewed(c.id),
                                child: const Text('Mark Reviewed'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
