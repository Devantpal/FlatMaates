import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/widgets/flatmaates_logo.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/domain/flat_models.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../notifications/providers/notifications_providers.dart';
import '../domain/flat_dashboard_models.dart';
import 'flat_dashboard_providers.dart';

enum _DashboardMenuAction {
  members,
  presence,
  balances,
  settlements,
  personalLedger,
  statements,
  notificationSettings,
  notificationDetection,
  invites,
  allFlats,
  logout,
}

/// Primary authenticated home screen for an active flat.
class FlatDashboardScreen extends ConsumerWidget {
  const FlatDashboardScreen({
    super.key,
    required this.flatId,
  });

  final String flatId;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _friendlyError(Object err) {
    if (err is AuthorizationError) {
      return 'You no longer have access to this flat.';
    }
    if (err is AuthenticationError) {
      return 'Your session has expired. Please sign in again.';
    }
    if (err is NetworkError) {
      return 'Unable to load your flat dashboard.\nPlease check your internet connection and try again.';
    }
    return 'Something went wrong on the server.\nPlease try again shortly.';
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(flatDashboardProvider(flatId));
    ref.invalidate(myFlatsProvider);
    ref.invalidate(unreadNotificationsCountProvider);
    await ref.read(flatDashboardProvider(flatId).future).catchError((_) {
      return const FlatDashboardSummary(
        flatId: '',
        flatName: '',
        flatStatus: 'ACTIVE',
        callerMemberId: '',
        callerRole: 'MEMBER',
        activeMembersCount: 0,
        totalMembersCount: 0,
        currentMonthExpensePaise: 0,
        lastMonthExpensePaise: 0,
        averageMonthlyExpensePaise: 0,
        completedMonthsCount: 0,
        monthlySeries: [],
        sharedBalancePaise: 0,
        pendingApprovalsCount: 0,
        pendingSettlementsCount: 0,
        pendingPersonalRepaymentsCount: 0,
        finalizedStatementsCount: 0,
        personalGivenPaise: 0,
        personalReceivedPaise: 0,
        personalNetPaise: 0,
        personalOwedToYouPaise: 0,
        personalYouOwePaise: 0,
        recentExpenses: [],
        recentPersonalActivity: [],
      );
    });
  }

  Future<void> _openFlatSwitcher(
    BuildContext context,
    WidgetRef ref,
    List<Flat> flats,
  ) async {
    final activeFlats =
        flats.where((f) => f.status == FlatStatus.active).toList();
    if (activeFlats.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'My Flats',
                style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              ...activeFlats.map((flat) {
                final isCurrent = flat.id == flatId;
                return ListTile(
                  leading: Icon(
                    isCurrent ? Icons.check_circle : Icons.apartment_outlined,
                    color: isCurrent
                        ? Theme.of(sheetCtx).colorScheme.primary
                        : null,
                  ),
                  title: Text(
                    flat.name,
                    style: TextStyle(
                      fontWeight:
                          isCurrent ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    isCurrent ? 'Current flat' : 'Tap to switch',
                  ),
                  onTap: () async {
                    Navigator.of(sheetCtx).pop();
                    if (isCurrent) return;
                    final user = ref.read(authStateStreamProvider).value;
                    if (user != null) {
                      await ref
                          .read(lastSelectedFlatStorageProvider)
                          .write(user.id, flat.id);
                    }
                    ref.invalidate(flatDashboardProvider(flatId));
                    if (context.mounted) {
                      context.go('/flats/${flat.id}/dashboard');
                    }
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _handleMenuAction(
    BuildContext context,
    WidgetRef ref,
    _DashboardMenuAction action,
  ) {
    switch (action) {
      case _DashboardMenuAction.members:
        context.push('/flats/$flatId/members');
      case _DashboardMenuAction.presence:
        context.push('/flats/$flatId/presence');
      case _DashboardMenuAction.balances:
        context.push('/flats/$flatId/balances');
      case _DashboardMenuAction.settlements:
        context.push('/flats/$flatId/settlements');
      case _DashboardMenuAction.personalLedger:
        context.push('/flats/$flatId/personal-ledger');
      case _DashboardMenuAction.statements:
        context.push('/flats/$flatId/statements');
      case _DashboardMenuAction.notificationSettings:
        context.push('/notifications/settings');
      case _DashboardMenuAction.notificationDetection:
        context.push('/detection/settings');
      case _DashboardMenuAction.invites:
        context.push('/flats/$flatId/invite');
      case _DashboardMenuAction.allFlats:
        context.push(AppRoutes.flats);
      case _DashboardMenuAction.logout:
        ref.read(authControllerProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(flatDashboardProvider(flatId));
    final flatsAsync = ref.watch(myFlatsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final user = ref.watch(authStateStreamProvider).value;
    final flats = flatsAsync.value ?? const <Flat>[];
    final canSwitchFlat =
        flats.where((f) => f.status == FlatStatus.active).length > 1;
    final summary = dashAsync.value;
    final flatTitle = summary?.flatName ??
        flats.where((f) => f.id == flatId).firstOrNull?.name ??
        'FlatMaates';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: canSwitchFlat
              ? () => _openFlatSwitcher(context, ref, flats)
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FlatMaatesLogo(size: 28),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    flatTitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (canSwitchFlat) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_drop_down, size: 22),
                ],
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoutes.notifications),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          PopupMenuButton<_DashboardMenuAction>(
            tooltip: 'More',
            icon: const Icon(Icons.more_vert),
            onSelected: (action) => _handleMenuAction(context, ref, action),
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: _DashboardMenuAction.members,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.group_outlined),
                  title: Text('Members'),
                ),
              ),
              const PopupMenuItem(
                value: _DashboardMenuAction.presence,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.event_available_outlined),
                  title: Text('Presence'),
                ),
              ),
              const PopupMenuItem(
                value: _DashboardMenuAction.balances,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.account_balance_wallet_outlined),
                  title: Text('Balances'),
                ),
              ),
              const PopupMenuItem(
                value: _DashboardMenuAction.settlements,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.swap_horiz_outlined),
                  title: Text('Settlements'),
                ),
              ),
              const PopupMenuItem(
                value: _DashboardMenuAction.personalLedger,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.person_outline),
                  title: Text('Personal Ledger'),
                ),
              ),
              const PopupMenuItem(
                value: _DashboardMenuAction.statements,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.receipt_long_outlined),
                  title: Text('Monthly Statements'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: _DashboardMenuAction.notificationSettings,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.tune_outlined),
                  title: Text('Notification Settings'),
                ),
              ),
              const PopupMenuItem(
                value: _DashboardMenuAction.notificationDetection,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.notifications_active_outlined),
                  title: Text('Notification Detection'),
                ),
              ),
              if (summary?.canManageFlat ?? false)
                const PopupMenuItem(
                  value: _DashboardMenuAction.invites,
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.person_add_outlined),
                    title: Text('Invite Flatmates'),
                  ),
                ),
              const PopupMenuItem(
                value: _DashboardMenuAction.allFlats,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.apartment_outlined),
                  title: Text('All Flats'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: _DashboardMenuAction.logout,
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.logout),
                  title: Text('Logout'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: dashAsync.when(
        loading: () => const _DashboardLoadingSkeleton(),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 52),
                const SizedBox(height: 16),
                Text(
                  _friendlyError(err),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      ref.invalidate(flatDashboardProvider(flatId)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (data.isFromCache) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.offline_bolt_outlined,
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Updated from cached data • Offline mode',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSecondaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              _DashboardHeader(
                greeting: _greeting(),
                userName: user?.fullName,
                summary: data,
              ),
              const SizedBox(height: 16),
              _ThisMonthHeroCard(flatId: flatId, summary: data),
              const SizedBox(height: 12),
              _SecondaryMetricsGrid(flatId: flatId, summary: data),
              const SizedBox(height: 16),
              _ActiveMembersCard(flatId: flatId, summary: data),
              const SizedBox(height: 16),
              _SharedPositionCard(flatId: flatId, summary: data),
              const SizedBox(height: 16),
              _PersonalSummaryCard(flatId: flatId, summary: data),
              const SizedBox(height: 20),
              _NeedsAttentionSection(flatId: flatId, summary: data),
              const SizedBox(height: 20),
              _QuickActionsSection(flatId: flatId, summary: data),
              const SizedBox(height: 20),
              _MonthlyOverviewCard(summary: data),
              const SizedBox(height: 20),
              _RecentExpensesSection(flatId: flatId, summary: data),
              const SizedBox(height: 20),
              _RecentPersonalActivitySection(flatId: flatId, summary: data),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.greeting,
    required this.userName,
    required this.summary,
  });

  final String greeting;
  final String? userName;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = (userName != null && userName!.trim().isNotEmpty)
        ? userName!.trim()
        : 'Flatmate';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, $displayName',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${summary.flatName} • ${summary.activeMembersCount} active members',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(summary.callerRole),
            ),
          ],
        ),
      ],
    );
  }
}

class _ThisMonthHeroCard extends StatelessWidget {
  const _ThisMonthHeroCard({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = summary.monthOverMonthChangePercent;
    String comparisonText;
    if (pct == null) {
      comparisonText = 'No previous month history';
    } else if (pct.abs() < 0.05) {
      comparisonText = 'Same as last month';
    } else {
      comparisonText =
          '${pct > 0 ? '↑' : '↓'} ${pct.abs().toStringAsFixed(1)}% vs last month';
    }

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/flats/$flatId/balances'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This Month',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formatInr(summary.currentMonthExpensePaise),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                comparisonText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryMetricsGrid extends StatelessWidget {
  const _SecondaryMetricsGrid({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasApprovals = summary.pendingApprovalsCount > 0;

    final cards = [
      _MetricCard(
        icon: Icons.history_outlined,
        label: 'Last Month',
        value: _formatInr(summary.lastMonthExpensePaise),
        subtitle: 'View statements',
        onTap: () => context.push('/flats/$flatId/statements'),
      ),
      _MetricCard(
        icon: Icons.insights_outlined,
        label: 'Average Monthly Expense',
        value: _formatInr(summary.averageMonthlyExpensePaise),
        subtitle: summary.completedMonthsCount > 0
            ? 'Completed months (${summary.completedMonthsCount})'
            : 'Completed historical months',
        onTap: () => context.push('/flats/$flatId/statements'),
      ),
      _MetricCard(
        icon: hasApprovals
            ? Icons.pending_actions_outlined
            : Icons.check_circle_outline,
        label: 'Pending Approvals',
        value: '${summary.pendingApprovalsCount}',
        subtitle: hasApprovals
            ? '${summary.pendingApprovalsCount} waiting for review'
            : 'All caught up',
        cardColor: hasApprovals
            ? theme.colorScheme.tertiaryContainer.withValues(alpha: 0.65)
            : null,
        onTap: () => context.push('/detection/candidates'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 680 ? 3 : 2;
        const spacing = 10.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (card) => SizedBox(
                  width: itemWidth,
                  child: card,
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    this.cardColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color? cardColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: cardColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveMembersCard extends StatelessWidget {
  const _ActiveMembersCard({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/flats/$flatId/members'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.group_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Active Members',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${summary.activeMembersCount} / ${summary.totalMembersCount}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right),
                ],
              ),
              if (summary.activeMembersPreview.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: summary.activeMembersPreview
                      .map(
                        (m) => Chip(
                          avatar: CircleAvatar(
                            child: Text(
                              m.initials,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          label: Text(m.fullName),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SharedPositionCard extends StatelessWidget {
  const _SharedPositionCard({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bal = summary.sharedBalancePaise;
    final positionText = bal > 0
        ? 'You are owed ${_formatInr(bal)}'
        : bal < 0
            ? 'You owe ${_formatInr(bal.abs())}'
            : 'Settled';

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/flats/$flatId/balances'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shared Flat Finances',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Shared Balance: $positionText',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _NeedsAttentionSection extends StatelessWidget {
  const _NeedsAttentionSection({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = <Widget>[];

    if (summary.pendingApprovalsCount > 0) {
      items.add(
        ListTile(
          leading: const Icon(Icons.pending_actions_outlined),
          title: Text(
            '${summary.pendingApprovalsCount} expense(s) awaiting approval',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/detection/candidates'),
        ),
      );
    }
    if (summary.pendingSettlementsCount > 0) {
      items.add(
        ListTile(
          leading: const Icon(Icons.swap_horiz_outlined),
          title: Text(
            '${summary.pendingSettlementsCount} settlement(s) pending',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/flats/$flatId/settlements'),
        ),
      );
    }
    if (summary.pendingPersonalRepaymentsCount > 0) {
      items.add(
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(
            '${summary.pendingPersonalRepaymentsCount} personal repayment(s) outstanding',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/flats/$flatId/personal-ledger'),
        ),
      );
    }
    if (summary.finalizedStatementsCount > 0) {
      items.add(
        ListTile(
          leading: const Icon(Icons.receipt_long_outlined),
          title: const Text('Monthly statement ready'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/flats/$flatId/statements'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Needs Your Attention',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: items.isEmpty
              ? const ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('Everything is up to date'),
                  subtitle: Text('No pending approvals or settlements.'),
                )
              : Column(children: items),
        ),
      ],
    );
  }
}

class _PersonalSummaryCard extends StatelessWidget {
  const _PersonalSummaryCard({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final netPrefix = summary.personalNetPaise > 0
        ? '+'
        : summary.personalNetPaise < 0
            ? '-'
            : '';

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/flats/$flatId/personal-ledger'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Personal Ledger (Separate from Shared)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                label: 'You are owed',
                value: _formatInr(summary.personalOwedToYouPaise),
              ),
              const SizedBox(height: 6),
              _SummaryRow(
                label: 'You owe',
                value: _formatInr(summary.personalYouOwePaise),
              ),
              const Divider(height: 18),
              _SummaryRow(
                label: 'Net personal position',
                value: '$netPrefix${_formatInr(summary.personalNetPaise.abs())}',
                bold: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => context.push('/flats/$flatId/settlements/new'),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Settle'),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  context.push('/flats/$flatId/personal-ledger/new'),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Personal Transaction'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.push('/flats/$flatId/balances'),
              icon: const Icon(Icons.account_balance_wallet_outlined),
              label: const Text('Balances'),
            ),
            if (summary.canManageFlat)
              OutlinedButton.icon(
                onPressed: () => context.push('/flats/$flatId/invite'),
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Invite Flatmate'),
              ),
          ],
        ),
      ],
    );
  }
}

class _MonthlyOverviewCard extends StatelessWidget {
  const _MonthlyOverviewCard({required this.summary});

  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final series = summary.monthlySeries;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly Expenses',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (series.isEmpty)
              Text(
                'No expense history yet\nYour monthly spending trend will appear here.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              _MonthlyBarChart(series: series),
          ],
        ),
      ),
    );
  }
}

class _MonthlyBarChart extends StatelessWidget {
  const _MonthlyBarChart({required this.series});

  final List<DashboardMonthlyPoint> series;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxPaise = series.fold<int>(
      1,
      (prev, item) => item.totalPaise > prev ? item.totalPaise : prev,
    );

    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: series.map((point) {
          final ratio = point.totalPaise <= 0
              ? 0.04
              : (point.totalPaise / maxPaise).clamp(0.08, 1.0);
          final label = point.monthKey.length >= 7
              ? point.monthKey.substring(2, 7)
              : point.monthKey;
          return Expanded(
            child: Semantics(
              label: '${point.monthKey}: ${_formatInr(point.totalPaise)}',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      _formatCompactInr(point.totalPaise),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: ratio,
                          widthFactor: series.length == 1 ? 0.25 : 0.65,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RecentExpensesSection extends StatelessWidget {
  const _RecentExpensesSection({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Shared Transactions',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: summary.recentExpenses.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No expenses yet',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Start recording shared expenses to see your financial overview here.',
                      ),
                    ],
                  ),
                )
              : Column(
                  children: summary.recentExpenses
                      .map(
                        (e) => ListTile(
                          leading: const Icon(Icons.receipt_outlined),
                          title: Text(e.description),
                          subtitle: Text('Paid by ${e.payerName}'),
                          trailing: Text(
                            _formatInr(e.amountPaise),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onTap: () => context.push('/flats/$flatId/balances'),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }
}

class _RecentPersonalActivitySection extends StatelessWidget {
  const _RecentPersonalActivitySection({
    required this.flatId,
    required this.summary,
  });

  final String flatId;
  final FlatDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personal Activity',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: summary.recentPersonalActivity.isEmpty
              ? ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('No personal activity yet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/flats/$flatId/personal-ledger'),
                )
              : Column(
                  children: summary.recentPersonalActivity
                      .map(
                        (p) => ListTile(
                          leading: Icon(
                            p.kind == 'REPAYMENT'
                                ? Icons.check_circle_outline
                                : Icons.swap_horiz,
                          ),
                          title: Text('${p.fromName} → ${p.toName}'),
                          subtitle: Text(
                            p.kind == 'REPAYMENT'
                                ? 'Personal repayment'
                                : (p.description ?? 'Personal transaction'),
                          ),
                          trailing: Text(
                            _formatInr(p.amountPaise),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onTap: () =>
                              context.push('/flats/$flatId/personal-ledger'),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }
}

class _DashboardLoadingSkeleton extends StatelessWidget {
  const _DashboardLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget box(double height) => Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        box(64),
        const SizedBox(height: 16),
        box(108),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: box(96)),
            const SizedBox(width: 10),
            Expanded(child: box(96)),
          ],
        ),
        const SizedBox(height: 16),
        box(84),
        const SizedBox(height: 16),
        box(130),
        const SizedBox(height: 16),
        box(140),
      ],
    );
  }
}

String _formatInr(int paise) {
  final sign = paise < 0 ? '-' : '';
  final abs = paise.abs();
  final rupees = abs ~/ 100;
  final rem = abs % 100;
  return '$sign₹$rupees.${rem.toString().padLeft(2, '0')}';
}

String _formatCompactInr(int paise) {
  final rupees = paise ~/ 100;
  if (rupees >= 1000) {
    return '₹${(rupees / 1000).toStringAsFixed(1)}k';
  }
  return '₹$rupees';
}
