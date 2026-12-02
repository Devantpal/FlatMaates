import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/financial_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/member_outstanding_balance_models.dart';
import '../domain/settlement_suggestion.dart';
import 'member_outstanding_balances_providers.dart';

class FlatBalancesScreen extends ConsumerWidget {
  const FlatBalancesScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balancesAsync = ref.watch(outstandingBalancesForFlatProvider(flatId));
    final suggestionsAsync = ref.watch(settlementSuggestionsProvider(flatId));
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Balances & Reconciliation'),
        actions: [
          IconButton(
            tooltip: 'Settlement History',
            icon: const Icon(Icons.history),
            onPressed: () => context.push('/flats/$flatId/settlements'),
          ),
        ],
      ),
      body: balancesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load flat balances.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      ref.invalidate(outstandingBalancesForFlatProvider(flatId));
                      ref.invalidate(flatMembersProvider(flatId));
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (balances) {
          final members = membersAsync.value ?? const <FlatMember>[];
          final memberById = {for (final m in members) m.id: m};
          final currentMember = members
              .where((m) => m.userId == currentUserId && m.status.isActive)
              .firstOrNull;
          final currentBalance = currentMember == null
              ? null
              : balances
                  .where((b) => b.memberId == currentMember.id)
                  .firstOrNull;

          var totalReceivablePaise = 0;
          var totalPayablePaise = 0;
          var totalSettledPaise = 0;
          for (final b in balances) {
            if (b.outstandingBalancePaise > 0) {
              totalReceivablePaise += b.outstandingBalancePaise;
            } else if (b.outstandingBalancePaise < 0) {
              totalPayablePaise += -b.outstandingBalancePaise;
            }
            totalSettledPaise += b.settlementPaidPaise;
          }

          final activeCount = members.where((m) => m.status.isActive).length;
          final canInitiateSettlement = currentMember != null && activeCount > 1;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(outstandingBalancesForFlatProvider(flatId));
              ref.invalidate(flatMembersProvider(flatId));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _BalanceSummaryCard(
                  currentBalance: currentBalance,
                  totalReceivablePaise: totalReceivablePaise,
                  totalPayablePaise: totalPayablePaise,
                  totalSettledPaise: totalSettledPaise,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (canInitiateSettlement)
                      FilledButton.icon(
                        onPressed: () =>
                            context.push('/flats/$flatId/settlements/new'),
                        icon: const Icon(Icons.payments_outlined),
                        label: const Text('Record Settlement'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/flats/$flatId/settlements'),
                      icon: const Icon(Icons.history),
                      label: const Text('Settlement History'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _SuggestedSettlementsSection(
                  flatId: flatId,
                  suggestionsAsync: suggestionsAsync,
                  hasBalances: balances.isNotEmpty,
                  memberById: memberById,
                  currentMember: currentMember,
                ),
                const SizedBox(height: 20),
                Text(
                  'Active Member Balances',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (balances.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No active member balances to display.'),
                    ),
                  )
                else
                  ...balances.map((b) {
                    final member = memberById[b.memberId];
                    final name = (member?.fullName.trim().isNotEmpty ?? false)
                        ? member!.fullName
                        : 'FlatMaates Member';
                    final isSelf = currentMember?.id == b.memberId;
                    final canSettleWithMember = currentMember != null &&
                        currentBalance != null &&
                        currentBalance.owes &&
                        b.isOwed &&
                        !isSelf;

                    final suggestedPaise = canSettleWithMember
                        ? ((-currentBalance.outstandingBalancePaise) <
                                b.outstandingBalancePaise
                            ? -currentBalance.outstandingBalancePaise
                            : b.outstandingBalancePaise)
                        : 0;

                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(name[0].toUpperCase()),
                        ),
                        title: Text('$name${isSelf ? ' (You)' : ''}'),
                        subtitle: Text(_formatPosition(b.outstandingBalancePaise)),
                        trailing: canSettleWithMember
                            ? TextButton(
                                onPressed: () => context.push(
                                  '/flats/$flatId/settlements/new?toMemberId=${b.memberId}&amountPaise=$suggestedPaise',
                                ),
                                child: const Text('Settle Up'),
                              )
                            : _PositionBadge(
                                outstandingPaise: b.outstandingBalancePaise,
                              ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _formatPosition(int paise) {
    if (paise > 0) {
      return 'Receives ${Money.fromPaise(paise).formatInr()}';
    }
    if (paise < 0) {
      return 'Owes ${Money.fromPaise(-paise).formatInr()}';
    }
    return 'Settled';
  }
}

class _BalanceSummaryCard extends StatelessWidget {
  const _BalanceSummaryCard({
    required this.currentBalance,
    required this.totalReceivablePaise,
    required this.totalPayablePaise,
    required this.totalSettledPaise,
  });

  final MemberOutstandingBalance? currentBalance;
  final int totalReceivablePaise;
  final int totalPayablePaise;
  final int totalSettledPaise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myText = currentBalance == null
        ? 'Not an active member'
        : FlatBalancesScreen._formatPosition(
            currentBalance!.outstandingBalancePaise,
          );

    final balPaise = currentBalance?.outstandingBalancePaise ?? 0;
    final balColor = balPaise > 0
        ? FinancialColors.debitFor(context)
        : balPaise < 0
            ? FinancialColors.creditFor(context)
            : FinancialColors.neutralFor(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your Position', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(
              myText,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: balColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Total Receivable',
                    value: Money.fromPaise(totalReceivablePaise).formatInr(),
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Total Payable',
                    value: Money.fromPaise(totalPayablePaise).formatInr(),
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Settled',
                    value: Money.fromPaise(totalSettledPaise).formatInr(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class _PositionBadge extends StatelessWidget {
  const _PositionBadge({required this.outstandingPaise});

  final int outstandingPaise;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (label, color) = switch (outstandingPaise) {
      > 0 => ('Receives', colorScheme.primary),
      < 0 => ('Owes', colorScheme.error),
      _ => ('Settled', colorScheme.outline),
    };
    return Text(
      label,
      style: TextStyle(fontWeight: FontWeight.w600, color: color),
    );
  }
}

class _SuggestedSettlementsSection extends StatelessWidget {
  const _SuggestedSettlementsSection({
    required this.flatId,
    required this.suggestionsAsync,
    required this.hasBalances,
    required this.memberById,
    required this.currentMember,
  });

  final String flatId;
  final AsyncValue<List<SettlementSuggestion>> suggestionsAsync;
  final bool hasBalances;
  final Map<String, FlatMember> memberById;
  final FlatMember? currentMember;

  String _memberName(String memberId) {
    final member = memberById[memberId];
    if (member != null && member.fullName.trim().isNotEmpty) {
      return member.fullName;
    }
    return 'FlatMaates Member';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Suggested Settlements',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Recommended',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Proposed repayments from current outstanding balances.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        suggestionsAsync.when(
          loading: () => const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            ),
          ),
          error: (_, _) => const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Unable to compute suggested settlements.'),
            ),
          ),
          data: (suggestions) {
            if (!hasBalances || suggestions.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    hasBalances
                        ? 'All balances are settled. No transfers needed.'
                        : 'No outstanding balances to simplify.',
                  ),
                ),
              );
            }
            return Column(
              children: suggestions.map((s) {
                final fromName = _memberName(s.fromMemberId);
                final toName = _memberName(s.toMemberId);
                final amountLabel = s.amount.formatInr();
                final isFromSelf = currentMember?.id == s.fromMemberId;
                final canAct = currentMember != null &&
                    (isFromSelf || currentMember!.role.canManageMembers);

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.swap_horiz),
                    title: Text('$fromName → $toName'),
                    subtitle: Text('Suggested • $amountLabel'),
                    trailing: canAct
                        ? FilledButton.tonal(
                            onPressed: () => context.push(
                              '/flats/$flatId/settlements/new?toMemberId=${s.toMemberId}&amountPaise=${s.amountPaise}',
                            ),
                            child: Text(
                              isFromSelf ? 'Pay $amountLabel' : 'Settle',
                            ),
                          )
                        : Text(
                            amountLabel,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                );
              }).toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}
