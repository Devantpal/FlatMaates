import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/settlement_models.dart';
import 'settlements_providers.dart';

class SettlementHistoryScreen extends ConsumerWidget {
  const SettlementHistoryScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settlementsAsync = ref.watch(flatSettlementsProvider(flatId));
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final actionState = ref.watch(settlementsControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    final memberNames = {
      for (final m in members)
        m.id: m.fullName.trim().isNotEmpty ? m.fullName : 'FlatMaates Member',
    };
    final currentMember = members
        .where((m) => m.userId == currentUserId && m.status.isActive)
        .firstOrNull;
    final isAdminOrOwner = currentMember?.role == FlatRole.owner ||
        currentMember?.role == FlatRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settlement History'),
        actions: [
          if (currentMember != null)
            IconButton(
              tooltip: 'Record Settlement',
              icon: const Icon(Icons.add),
              onPressed: () => context.push('/flats/$flatId/settlements/new'),
            ),
        ],
      ),
      body: Column(
        children: [
          if (actionState.failure != null)
            MaterialBanner(
              content: Text(actionState.failure!.userMessage),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(settlementsControllerProvider.notifier)
                      .clearError(),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: settlementsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) {
                final msg = err is AppFailure
                    ? err.userMessage
                    : 'Unable to load settlements.';
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(msg),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () =>
                            ref.invalidate(flatSettlementsProvider(flatId)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              },
              data: (settlements) {
                if (settlements.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.receipt_long_outlined, size: 52),
                          const SizedBox(height: 12),
                          const Text('No settlements recorded yet.'),
                          if (currentMember != null) ...[
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () =>
                                  context.push('/flats/$flatId/settlements/new'),
                              child: const Text('Record Settlement'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(flatSettlementsProvider(flatId)),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: settlements.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final s = settlements[index];
                      final fromName =
                          memberNames[s.fromMemberId] ?? 'FlatMaates Member';
                      final toName =
                          memberNames[s.toMemberId] ?? 'FlatMaates Member';
                      final isParticipant = currentMember != null &&
                          (s.fromMemberId == currentMember.id ||
                              s.toMemberId == currentMember.id);
                      final isSender = currentMember != null &&
                          s.fromMemberId == currentMember.id;

                      final canComplete = s.status == SettlementStatus.pending &&
                          (isAdminOrOwner || isParticipant);
                      final canCancel = s.status == SettlementStatus.pending &&
                          (isAdminOrOwner || isSender || s.createdBy == currentUserId);

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$fromName → $toName',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  Text(
                                    s.amount.formatInr(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${s.status.dbValue} • ${s.paymentMethod.dbValue}',
                              ),
                              Text(
                                'Initiated: ${_formatDate(s.initiatedAt)}'
                                '${s.confirmedAt != null ? ' • Confirmed: ${_formatDate(s.confirmedAt!)}' : ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (s.reference != null)
                                Text('Ref: ${s.reference}'),
                              if (s.note != null) Text('Note: ${s.note}'),
                              if (canComplete || canCancel) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    if (canComplete)
                                      FilledButton(
                                        onPressed: actionState.isLoading
                                            ? null
                                            : () => ref
                                                .read(
                                                  settlementsControllerProvider
                                                      .notifier,
                                                )
                                                .completeSettlement(
                                                  flatId: flatId,
                                                  settlementId: s.id,
                                                ),
                                        child: const Text('Complete'),
                                      ),
                                    if (canCancel)
                                      OutlinedButton(
                                        onPressed: actionState.isLoading
                                            ? null
                                            : () => ref
                                                .read(
                                                  settlementsControllerProvider
                                                      .notifier,
                                                )
                                                .cancelSettlement(
                                                  flatId: flatId,
                                                  settlementId: s.id,
                                                ),
                                        child: const Text('Cancel'),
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
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime dt) =>
      dt.toLocal().toString().split('.').first;
}
