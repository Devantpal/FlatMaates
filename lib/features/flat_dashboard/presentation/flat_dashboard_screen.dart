import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/realtime/flat_realtime_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../expenses/domain/expense_draft_models.dart';
import '../../expenses/presentation/expense_drafts_providers.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../notifications/providers/notifications_providers.dart';
import '../../settlements/domain/member_outstanding_balance_models.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import '../domain/flat_dashboard_models.dart';
import 'flat_dashboard_providers.dart';

/// Primary authenticated Home / Overview screen matching Reference Pages 1–3 & 25.
class FlatDashboardScreen extends ConsumerStatefulWidget {
  const FlatDashboardScreen({
    super.key,
    required this.flatId,
  });

  final String flatId;

  @override
  ConsumerState<FlatDashboardScreen> createState() =>
      _FlatDashboardScreenState();
}

class _FlatDashboardScreenState extends ConsumerState<FlatDashboardScreen> {
  String? _selectedMonthKey;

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

  Future<void> _refresh() async {
    ref.invalidate(flatDashboardProvider(widget.flatId));
    ref.invalidate(myFlatsProvider);
    ref.invalidate(unreadNotificationsCountProvider);
    ref.invalidate(flatMembersProvider(widget.flatId));
    ref.invalidate(flatExpenseDraftsProvider(widget.flatId));
    ref.invalidate(outstandingBalancesForFlatProvider(widget.flatId));
    await ref
        .read(flatDashboardProvider(widget.flatId).future)
        .catchError((_) => const FlatDashboardSummary(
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
            ));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(flatRealtimeSyncProvider(widget.flatId));

    final summaryAsync = ref.watch(flatDashboardProvider(widget.flatId));
    final user = ref.watch(authStateStreamProvider).value;
    final members =
        ref.watch(flatMembersProvider(widget.flatId)).value ?? const <FlatMember>[];
    final drafts =
        ref.watch(flatExpenseDraftsProvider(widget.flatId)).value ??
            const <ExpenseDraft>[];
    final balancesAsync =
        ref.watch(outstandingBalancesForFlatProvider(widget.flatId));
    final memberBalances =
        balancesAsync.value ?? const <MemberOutstandingBalance>[];

    final flatName = summaryAsync.value?.flatName ?? 'Koramangala 4B';
    final rawFullName = user?.fullName;
    final firstName = (rawFullName != null && rawFullName.isNotEmpty
            ? rawFullName
            : 'Rahul')
        .split(' ')
        .first;

    return AppScaffold(
      flatId: widget.flatId,
      flatName: flatName,
      userName: firstName,
      currentTab: AppNavTab.home,
      body: summaryAsync.when(
        loading: () => const AppLoadingState(itemCount: 4),
        error: (err, _) => AppErrorState(
          message: _friendlyError(err),
          onRetry: _refresh,
        ),
        data: (summary) {
          final monthOptions = _buildMonthOptions(summary);
          final activeMonth = _selectedMonthKey ?? monthOptions.first;
          final pendingDrafts = drafts
              .where((d) =>
                  d.status == ExpenseDraftStatus.reviewRequired ||
                  d.status == ExpenseDraftStatus.draft ||
                  d.status == ExpenseDraftStatus.edited)
              .toList();

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                14,
                AppSpacing.pageHorizontal,
                24,
              ),
              children: [
                if (summary.isFromCache) ...[
                  const InfoBannerCard(
                    title: 'Offline Cached View',
                    description:
                        'Showing last synced flat data. Pull down to refresh.',
                    icon: Icons.cloud_off_outlined,
                    iconColor: AppColors.warning,
                  ),
                  const SizedBox(height: 12),
                ],
                // Greeting + Overview + Month Selector
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_greeting()}, $firstName',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${summary.flatName} Overview',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MonthDropdownPill(
                      value: activeMonth,
                      options: monthOptions,
                      onChanged: (val) => setState(() => _selectedMonthKey = val),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Hero Financial Card
                _HeroBalanceCard(
                  summary: summary,
                  onStatement: () =>
                      context.push('/flats/${widget.flatId}/statements'),
                  onPay: () =>
                      context.push('/flats/${widget.flatId}/settlements/new'),
                  onRequest: () =>
                      context.push('/flats/${widget.flatId}/settlements'),
                ),
                const SizedBox(height: 14),

                // 4x2 Quick Action Grid
                _QuickActionGrid(
                  flatId: widget.flatId,
                  pendingApprovalsCount: summary.pendingApprovalsCount,
                ),
                const SizedBox(height: 16),

                // Flatmate Shared Balances
                AppSectionHeader(
                  title: 'Flatmate Shared Balances',
                  actionLabel: 'Settle up →',
                  onAction: () =>
                      context.push('/flats/${widget.flatId}/settlements'),
                ),
                const SizedBox(height: 10),
                _FlatmateBalancesStrip(
                  summary: summary,
                  members: members,
                  balances: memberBalances,
                  onMemberTap: (memberId) => context.push(
                    '/flats/${widget.flatId}/members/$memberId',
                  ),
                ),
                const SizedBox(height: 14),

                // Personal Ledger (Separate)
                AppCard(
                  onTap: () =>
                      context.go('/flats/${widget.flatId}/personal-ledger'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.successSurface,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.handshake_outlined,
                          size: 18,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal Ledger (Separate)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Direct loans & repayments with flatmates',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            AppFormatters.inrPaise(
                              summary.personalNetPaise,
                              showPlus: true,
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: summary.personalNetPaise > 0
                                  ? AppColors.success
                                  : summary.personalNetPaise < 0
                                      ? AppColors.error
                                      : AppColors.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Open →',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Awaiting Approval Queue Preview
                if (pendingDrafts.isNotEmpty ||
                    summary.pendingApprovalsCount > 0) ...[
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        AppSectionHeader(
                          title:
                              'Awaiting Approval (${pendingDrafts.isNotEmpty ? pendingDrafts.length : summary.pendingApprovalsCount})',
                          actionLabel: 'Review Queue',
                          onAction: () =>
                              context.push('/flats/${widget.flatId}/approvals'),
                        ),
                        if (pendingDrafts.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ...pendingDrafts.take(3).indexed.map((entry) {
                            final idx = entry.$1;
                            final draft = entry.$2;
                            final payerName = _resolveMemberName(
                              draft.payerMemberId ?? draft.createdBy,
                              members,
                            );
                            final statusKind =
                                draft.status == ExpenseDraftStatus.edited
                                    ? AppStatusKind.partial
                                    : AppStatusKind.pending;
                            final statusLabel =
                                draft.status == ExpenseDraftStatus.edited
                                    ? 'Partial'
                                    : 'Pending';
                            return Column(
                              children: [
                                if (idx > 0) const Divider(height: 16),
                                InkWell(
                                  onTap: () => context.push(
                                    '/flats/${widget.flatId}/approvals',
                                  ),
                                  child: Row(
                                    children: [
                                      AppAvatar(name: payerName, size: 34),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              draft.description,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimaryOf(
                                                    context),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '$payerName · ${AppFormatters.isoDate(draft.occurredAt)}',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.textMutedOf(
                                                    context),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            AppFormatters.inr(draft.amount),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimaryOf(
                                                  context),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          AppStatusText(
                                            label: statusLabel,
                                            kind: statusKind,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.chevron_right,
                                        size: 16,
                                        color: AppColors.textHint,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 2-Column Summary Cards (Settled This Cycle & Upcoming Bill)
                Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        onTap: () => context
                            .push('/flats/${widget.flatId}/settlements'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Settled This Cycle',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppFormatters.inrPaise(
                                summary.callerPaidThisMonthPaise > 0
                                    ? summary.callerPaidThisMonthPaise
                                    : 0,
                              ),
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Verified transfers',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppCard(
                        onTap: () =>
                            context.push('/flats/${widget.flatId}/utilities'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summary.dueBillsPreview.isNotEmpty
                                  ? 'Upcoming ${summary.dueBillsPreview.first.name}'
                                  : 'Upcoming Bills',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              summary.dueBillsPreview.isNotEmpty
                                  ? AppFormatters.inrPaise(summary
                                      .dueBillsPreview.first.expectedAmountPaise)
                                  : '₹0',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.warning,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              summary.dueBillsPreview.isNotEmpty
                                  ? '${summary.dueBillsPreview.first.status} · Tap to pay'
                                  : '${summary.pendingBillsCount} pending',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 4-Month Flat Spend + Category Bars
                _FourMonthSpendCard(
                  summary: summary,
                  onAnalytics: () =>
                      context.push('/flats/${widget.flatId}/analytics'),
                ),
                const SizedBox(height: 14),

                // Recent Shared Activity
                AppCard(
                  child: Column(
                    children: [
                      AppSectionHeader(
                        title: 'Recent Shared Activity',
                        actionLabel: 'All →',
                        onAction: () => context
                            .go('/flats/${widget.flatId}/shared-ledger'),
                      ),
                      const SizedBox(height: 10),
                      if (summary.recentExpenses.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'No recent shared expenses yet.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        )
                      else
                        ...summary.recentExpenses.take(4).indexed.map((entry) {
                          final idx = entry.$1;
                          final exp = entry.$2;
                          return Column(
                            children: [
                              if (idx > 0) const Divider(height: 16),
                              InkWell(
                                onTap: () => context.go(
                                    '/flats/${widget.flatId}/shared-ledger'),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color:
                                            AppColors.surfaceVariantOf(context),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.account_balance_wallet_outlined,
                                        size: 17,
                                        color: AppColors.textSecondaryOf(
                                            context),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            exp.description,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimaryOf(
                                                  context),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${exp.payerName} · ${_formatCategory(exp.category)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.textMutedOf(
                                                  context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          AppFormatters.inrPaise(
                                              exp.amountPaise),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimaryOf(
                                                context),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const AppStatusText(
                                          label: 'Approved',
                                          kind: AppStatusKind.approved,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 16,
                                      color: AppColors.textHint,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<String> _buildMonthOptions(FlatDashboardSummary summary) {
    final now = DateTime.now();
    final currentKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final keys = <String>{
      ...summary.monthlySeries.map((e) => e.monthKey),
      currentKey,
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    return keys;
  }

  String _resolveMemberName(String id, List<FlatMember> members) {
    for (final m in members) {
      if (m.id == id || m.userId == id) return m.fullName.split(' ').first;
    }
    return 'Flatmate';
  }

  String _formatCategory(String raw) {
    if (raw.isEmpty) return 'Other';
    final lower = raw.toLowerCase();
    if (lower == 'wifi') return 'Wi-Fi';
    return '${lower[0].toUpperCase()}${lower.substring(1)}';
  }
}

class _MonthDropdownPill extends StatelessWidget {
  const _MonthDropdownPill({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: options.contains(value) ? value : options.first,
          isDense: true,
          icon: Icon(
            Icons.keyboard_arrow_down,
            size: 16,
            color: AppColors.textSecondaryOf(context),
          ),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimaryOf(context),
          ),
          items: options
              .map(
                (k) => DropdownMenuItem(
                  value: k,
                  child: Text(AppFormatters.monthLabel(k)),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
        ),
      ),
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  const _HeroBalanceCard({
    required this.summary,
    required this.onStatement,
    required this.onPay,
    required this.onRequest,
  });

  final FlatDashboardSummary summary;
  final VoidCallback onStatement;
  final VoidCallback onPay;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final bal = summary.sharedBalancePaise;
    final statusSub = bal > 0
        ? 'Others owe you ${AppFormatters.inrPaise(bal)}'
        : bal < 0
            ? 'You owe flatmates ${AppFormatters.inrPaise(bal.abs())}'
            : 'Others owe you ₹0';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.heroCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your Net Shared Balance',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                  ),
                ),
              ),
              Material(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onStatement,
                  borderRadius: BorderRadius.circular(10),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      'Statement',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppFormatters.inrPaise(bal, showPlus: true),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            statusSub,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: Colors.white.withValues(alpha: 0.14),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _HeroStat(
                label: 'Flat Spend',
                value: AppFormatters.inrPaise(summary.currentMonthExpensePaise),
              ),
              _HeroStat(
                label: 'You Paid',
                value: AppFormatters.inrPaise(summary.callerPaidThisMonthPaise),
              ),
              _HeroStat(
                label: 'Prev. Carry',
                value: AppFormatters.inrPaise(
                  summary.callerPaidThisMonthPaise -
                      summary.callerShareThisMonthPaise,
                  showPlus: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: Material(
                    color: Colors.white,
                    borderRadius: AppRadius.button,
                    child: InkWell(
                      onTap: onPay,
                      borderRadius: AppRadius.button,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_outlined,
                              size: 16, color: AppColors.primary),
                          SizedBox(width: 6),
                          Text(
                            'Pay Flatmate',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: Material(
                    color: AppColors.primaryLight,
                    borderRadius: AppRadius.button,
                    child: InkWell(
                      onTap: onRequest,
                      borderRadius: AppRadius.button,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.north_east, size: 16, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'Request',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionGrid extends StatelessWidget {
  const _QuickActionGrid({
    required this.flatId,
    required this.pendingApprovalsCount,
  });

  final String flatId;
  final int pendingApprovalsCount;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        icon: Icons.add,
        label: 'Add Split',
        onTap: () => context.push('/flats/$flatId/expenses/new'),
      ),
      (
        icon: Icons.handshake_outlined,
        label: 'Personal',
        onTap: () => context.go('/flats/$flatId/personal-ledger'),
      ),
      (
        icon: Icons.receipt_long_outlined,
        label: 'Bills',
        onTap: () => context.push('/flats/$flatId/utilities'),
      ),
      (
        icon: Icons.check_box_outlined,
        label: pendingApprovalsCount > 0
            ? 'Approvals ($pendingApprovalsCount)'
            : 'Approvals',
        onTap: () => context.push('/flats/$flatId/approvals'),
      ),
      (
        icon: Icons.inbox_outlined,
        label: 'Detect',
        onTap: () => context.push('/detection/candidates?flatId=$flatId'),
      ),
      (
        icon: Icons.group_outlined,
        label: 'Members',
        onTap: () => context.push('/flats/$flatId/members'),
      ),
      (
        icon: Icons.description_outlined,
        label: 'Reports',
        onTap: () => context.push('/flats/$flatId/statements'),
      ),
      (
        icon: Icons.bar_chart,
        label: 'Analytics',
        onTap: () => context.push('/flats/$flatId/analytics'),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.08,
      ),
      itemBuilder: (context, index) {
        final item = actions[index];
        return AppCard(
          onTap: item.onTap,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 19, color: AppColors.accent),
              const SizedBox(height: 6),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FlatmateBalancesStrip extends StatelessWidget {
  const _FlatmateBalancesStrip({
    required this.summary,
    required this.members,
    required this.balances,
    required this.onMemberTap,
  });

  final FlatDashboardSummary summary;
  final List<FlatMember> members;
  final List<MemberOutstandingBalance> balances;
  final ValueChanged<String> onMemberTap;

  @override
  Widget build(BuildContext context) {
    final balanceMap = <String, int>{
      for (final b in balances) b.memberId: b.outstandingBalancePaise,
    };

    final items = members.isNotEmpty
        ? members
            .map((m) => (
                  id: m.id,
                  name: m.fullName.split(' ').first,
                  avatarUrl: m.avatarUrl,
                  paise: balanceMap[m.id] ??
                      (m.id == summary.callerMemberId
                          ? summary.sharedBalancePaise
                          : 0),
                ))
            .toList()
        : summary.activeMembersPreview
            .map((m) => (
                  id: m.memberId,
                  name: m.fullName.split(' ').first,
                  avatarUrl: null as String?,
                  paise: balanceMap[m.memberId] ??
                      (m.memberId == summary.callerMemberId
                          ? summary.sharedBalancePaise
                          : 0),
                ))
            .toList();

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          final color = item.paise > 0
              ? AppColors.success
              : item.paise < 0
                  ? AppColors.error
                  : AppColors.textMutedOf(context);
          return SizedBox(
            width: 112,
            child: AppCard(
              onTap: () => onMemberTap(item.id),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppAvatar(
                    name: item.name,
                    avatarUrl: item.avatarUrl,
                    size: 38,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.inrPaise(item.paise, showPlus: true),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FourMonthSpendCard extends StatelessWidget {
  const _FourMonthSpendCard({
    required this.summary,
    required this.onAnalytics,
  });

  final FlatDashboardSummary summary;
  final VoidCallback onAnalytics;

  @override
  Widget build(BuildContext context) {
    final series = summary.monthlySeries.length > 4
        ? summary.monthlySeries.sublist(summary.monthlySeries.length - 4)
        : summary.monthlySeries;

    final maxPaise = series.isEmpty
        ? 1
        : math.max(1, series.map((e) => e.totalPaise).reduce(math.max));

    // Aggregate recent expenses by category for compact progress bars
    final catTotals = <String, int>{};
    for (final e in summary.recentExpenses) {
      catTotals[e.category] = (catTotals[e.category] ?? 0) + e.amountPaise;
    }
    final sortedCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final totalCatPaise = math.max(
      1,
      summary.currentMonthExpensePaise > 0
          ? summary.currentMonthExpensePaise
          : sortedCats.fold<int>(0, (s, e) => s + e.value),
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(
            title: '4-Month Flat Spend',
            actionLabel: 'Analytics →',
            onAction: onAnalytics,
          ),
          const SizedBox(height: 14),
          if (series.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Monthly spend chart will populate as expenses are added.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMutedOf(context),
                ),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: series.indexed.map((entry) {
                final isLast = entry.$1 == series.length - 1;
                final pt = entry.$2;
                final ratio = (pt.totalPaise / maxPaise).clamp(0.12, 1.0);
                final barHeight = 76.0 * ratio;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppFormatters.inrPaise(pt.totalPaise),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMutedOf(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: barHeight,
                          width: 44,
                          decoration: BoxDecoration(
                            color: isLast
                                ? AppColors.chartActiveBar
                                : AppColors.chartInactiveBar,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppFormatters.shortMonth(pt.monthKey),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight:
                                isLast ? FontWeight.w700 : FontWeight.w500,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          if (sortedCats.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            ...sortedCats.take(3).map((e) {
              final ratio = (e.value / totalCatPaise).clamp(0.03, 1.0);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _prettyCat(e.key),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        Text(
                          AppFormatters.inrPaise(e.value),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5,
                        backgroundColor: AppColors.surfaceVariantOf(context),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _prettyCat(String raw) {
    switch (raw.toUpperCase()) {
      case 'RENT':
        return 'Rent';
      case 'GROCERIES':
        return 'Groceries';
      case 'FOOD':
        return 'Food and Ordering';
      case 'WIFI':
        return 'Wi-Fi';
      case 'ELECTRICITY':
        return 'Electricity';
      default:
        if (raw.isEmpty) return 'Other';
        final lower = raw.toLowerCase();
        return '${lower[0].toUpperCase()}${lower.substring(1)}';
    }
  }
}
