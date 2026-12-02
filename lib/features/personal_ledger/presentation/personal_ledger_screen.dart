import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/personal_counterparty_calculator.dart';
import '../domain/personal_repayment.dart';
import '../domain/personal_transaction.dart';
import '../providers/personal_repayments_providers.dart';
import '../providers/personal_transactions_providers.dart';
import 'create_personal_repayment_screen.dart';

enum _HistoryFilter {
  all('All'),
  received('Received'),
  paid('Paid'),
  repayments('Repayments'),
  cancelled('Cancelled');

  const _HistoryFilter(this.label);
  final String label;
}

class _HistoryItem {
  const _HistoryItem({
    required this.occurredAt,
    required this.counterpartyName,
    required this.directionLabel,
    required this.amountPaise,
    required this.description,
    required this.statusLabel,
    required this.isCancelled,
    required this.isRepayment,
    required this.isPaidByMe,
  });

  final DateTime occurredAt;
  final String counterpartyName;
  final String directionLabel;
  final int amountPaise;
  final String description;
  final String statusLabel;
  final bool isCancelled;
  final bool isRepayment;
  final bool isPaidByMe;
}

/// Reference Page 19: Personal Ledger (Isolated from flat bills).
class PersonalLedgerScreen extends ConsumerStatefulWidget {
  const PersonalLedgerScreen({required this.flatId, super.key});

  final String flatId;

  @override
  ConsumerState<PersonalLedgerScreen> createState() =>
      _PersonalLedgerScreenState();
}

class _PersonalLedgerScreenState extends ConsumerState<PersonalLedgerScreen> {
  _HistoryFilter _historyFilter = _HistoryFilter.all;
  bool _showAllHistory = false;

  @override
  Widget build(BuildContext context) {
    final flatId = widget.flatId;
    final balancesAsync = ref.watch(personalBalancesProvider(flatId));
    final transactionsAsync =
        ref.watch(flatPersonalTransactionsProvider(flatId));
    final repaymentsAsync = ref.watch(personalRepaymentsProvider(flatId));
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final actionState = ref.watch(personalTransactionsControllerProvider);
    final repaymentActionState = ref.watch(personalRepaymentsControllerProvider);
    final currentUser = ref.watch(authStateStreamProvider).value ??
        ref.watch(authRepositoryProvider).getCurrentUser();
    final currentUserId = currentUser?.id;

    final members = membersAsync.value ?? const <FlatMember>[];
    final activeMembers =
        members.where((m) => m.status.isActive).toList(growable: false);
    final memberById = {for (final m in members) m.id: m};
    final currentMember =
        activeMembers.where((m) => m.userId == currentUserId).firstOrNull;
    final canRecord = currentMember != null && activeMembers.length > 1;
    final roommates = currentMember == null
        ? activeMembers
        : activeMembers
            .where((m) => m.id != currentMember.id)
            .toList(growable: false);

    return AppScaffold(
      flatId: flatId,
      currentTab: AppNavTab.personal,
      body: balancesAsync.hasError && !balancesAsync.hasValue
          ? AppErrorState(
              message: balancesAsync.error is AppFailure
                  ? (balancesAsync.error as AppFailure).userMessage
                  : 'Unable to load personal ledger.',
              onRetry: () {
                ref.invalidate(personalBalancesProvider(flatId));
                ref.invalidate(flatPersonalTransactionsProvider(flatId));
                ref.invalidate(personalOutstandingBalancesProvider(flatId));
                ref.invalidate(personalRepaymentsProvider(flatId));
                ref.invalidate(flatMembersProvider(flatId));
              },
            )
          : balancesAsync.when(
              loading: () => const AppLoadingState(itemCount: 3),
              error: (err, _) {
                final msg = err is AppFailure
                    ? err.userMessage
                    : 'Unable to load personal ledger.';
                return AppErrorState(
                  message: msg,
                  onRetry: () {
                    ref.invalidate(personalBalancesProvider(flatId));
                    ref.invalidate(flatPersonalTransactionsProvider(flatId));
                    ref.invalidate(
                        personalOutstandingBalancesProvider(flatId));
                    ref.invalidate(personalRepaymentsProvider(flatId));
                    ref.invalidate(flatMembersProvider(flatId));
                  },
                );
              },
              data: (balances) {
                final txs =
                    transactionsAsync.value ?? const <PersonalTransaction>[];
                final repayments =
                    repaymentsAsync.value ?? const <PersonalRepayment>[];

                // Compute per-counterparty obligations (never cross-netting).
                final overview = PersonalCounterpartyCalculator.compute(
                  currentMemberId: currentMember?.id,
                  roommates: roommates,
                  transactions: txs,
                  repayments: repayments,
                  fallbackBalances: balances,
                );

                // Fallback to personalBalances view when currentMember is null
                // (e.g. legacy widget tests without authUser override).
                final displayOwedToMe = currentMember != null
                    ? overview.totalOwedToMePaise
                    : balances
                        .where((b) => b.balancePaise < 0)
                        .fold<int>(0, (s, b) => s + b.balancePaise.abs());
                final displayIOwe = currentMember != null
                    ? overview.totalIOwePaise
                    : balances
                        .where((b) => b.balancePaise > 0)
                        .fold<int>(0, (s, b) => s + b.balancePaise);

                final pendingRepayments = repayments
                    .where((r) => r.status == PersonalRepaymentStatus.recorded)
                    .toList();

                final historyItems = _buildHistoryItems(
                  currentMemberId: currentMember?.id,
                  memberById: memberById,
                  transactions: txs,
                  repayments: repayments,
                );
                final filteredHistory = _filterHistory(historyItems);
                final visibleHistory = _showAllHistory
                    ? filteredHistory
                    : filteredHistory.take(8).toList(growable: false);

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(personalBalancesProvider(flatId));
                    ref.invalidate(flatPersonalTransactionsProvider(flatId));
                    ref.invalidate(
                        personalOutstandingBalancesProvider(flatId));
                    ref.invalidate(personalRepaymentsProvider(flatId));
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      14,
                      AppSpacing.pageHorizontal,
                      24,
                    ),
                    children: [
                      Text(
                        'Personal Ledger',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Member-to-member loans & repayments · Isolated from flat bills',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: '+ Record Personal Loan / Repayment',
                        height: 44,
                        onPressed: canRecord
                            ? () => context
                                .push('/flats/$flatId/personal-ledger/new')
                            : null,
                      ),
                      if (actionState.failure != null ||
                          repaymentActionState.failure != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.errorSurface,
                            borderRadius: AppRadius.input,
                            border: Border.all(color: AppColors.errorBorder),
                          ),
                          child: Text(
                            (repaymentActionState.failure ??
                                    actionState.failure)!
                                .userMessage,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // 2-Column Summary Cards: Owed To Me / I Owe
                      Row(
                        children: [
                          Expanded(
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Owed To Me',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMutedOf(context),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    AppFormatters.inrPaise(displayOwedToMe),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'I Owe',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMutedOf(context),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    AppFormatters.inrPaise(displayIOwe),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.error,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 3-Column Metrics Strip: Total Given / Total Received / Net Position
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _MiniMetric(
                                label: 'Total Given',
                                value: AppFormatters.inrPaise(
                                    overview.totalGivenPaise),
                              ),
                            ),
                            Expanded(
                              child: _MiniMetric(
                                label: 'Total Received',
                                value: AppFormatters.inrPaise(
                                    overview.totalReceivedPaise),
                              ),
                            ),
                            Expanded(
                              child: _MiniMetric(
                                label: 'Net Position',
                                value: AppFormatters.inrPaise(
                                  overview.netPositionPaise,
                                  showPlus: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'Outstanding by Person',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Per-Counterparty Rows (never cross-netted)
                      if (overview.counterparties.isEmpty)
                        const AppEmptyState(
                          icon: Icons.handshake_outlined,
                          title: 'No flatmates yet',
                          subtitle:
                              'Personal loans with flatmates will appear here.',
                        )
                      else
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          child: Column(
                            children:
                                overview.counterparties.indexed.map((entry) {
                              final idx = entry.$1;
                              final cp = entry.$2;
                              final member = cp.member;
                              final fullName = member.fullName;
                              final firstName = fullName.split(' ').first;
                              final netForYouPaise = cp.netBalancePaise;

                              final statusLine = netForYouPaise > 0
                                  ? '${cp.entryCount} entry(s) · $firstName owes you'
                                  : netForYouPaise < 0
                                      ? '${cp.entryCount} entry(s) · You owe $firstName'
                                      : '${cp.entryCount} entry(s) · All square';

                              final amountColor = netForYouPaise > 0
                                  ? AppColors.success
                                  : netForYouPaise < 0
                                      ? AppColors.error
                                      : AppColors.textMutedOf(context);

                              return Column(
                                children: [
                                  if (idx > 0) const Divider(height: 1),
                                  InkWell(
                                    onTap: netForYouPaise != 0 &&
                                            currentMember != null
                                        ? () {
                                            final debtorId = netForYouPaise > 0
                                                ? member.id
                                                : currentMember.id;
                                            final creditorId =
                                                netForYouPaise > 0
                                                    ? currentMember.id
                                                    : member.id;
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    CreatePersonalRepaymentScreen(
                                                  flatId: flatId,
                                                  debtorMemberId: debtorId,
                                                  creditorMemberId: creditorId,
                                                  outstandingPaise:
                                                      netForYouPaise.abs(),
                                                ),
                                              ),
                                            );
                                          }
                                        : () => context.push(
                                              '/flats/$flatId/personal-ledger/new',
                                            ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      child: Row(
                                        children: [
                                          AppAvatar(
                                            name: fullName,
                                            avatarUrl: member.avatarUrl,
                                            size: 38,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'You ↔ $fullName',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.textPrimaryOf(
                                                            context),
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  statusLine,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color:
                                                        AppColors.textMutedOf(
                                                            context),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            AppFormatters.inrPaise(
                                              netForYouPaise,
                                              showPlus: true,
                                            ),
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: amountColor,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures()
                                              ],
                                            ),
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
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),

                      // Pending Repayments awaiting confirmation
                      if (pendingRepayments.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Pending Repayments',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...pendingRepayments.map((r) {
                          final fromName =
                              memberById[r.fromMemberId]?.fullName ??
                                  'Flatmate';
                          final toName =
                              memberById[r.toMemberId]?.fullName ?? 'Flatmate';
                          final isCreditor = currentMember != null &&
                              r.toMemberId == currentMember.id;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '$fromName → $toName',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                      Text(
                                        AppFormatters.inrPaise(r.amountPaise),
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (isCreditor) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: AppButton(
                                            label: 'Cancel',
                                            variant:
                                                AppButtonVariant.destructive,
                                            height: 36,
                                            onPressed: () => ref
                                                .read(
                                                    personalRepaymentsControllerProvider
                                                        .notifier)
                                                .cancelRepayment(
                                                  flatId: flatId,
                                                  repaymentId: r.id,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }),
                      ],

                      // Complete Personal Transaction History
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Personal Transaction History',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                          if (filteredHistory.length > 8)
                            TextButton(
                              onPressed: () => setState(
                                  () => _showAllHistory = !_showAllHistory),
                              child: Text(
                                _showAllHistory
                                    ? 'Show Less'
                                    : 'View All Transactions',
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _HistoryFilter.values.map((f) {
                            final selected = _historyFilter == f;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(f.label),
                                selected: selected,
                                onSelected: (_) =>
                                    setState(() => _historyFilter = f),
                              ),
                            );
                          }).toList(growable: false),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (visibleHistory.isEmpty)
                        const AppEmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'No personal transactions',
                          subtitle:
                              'Recorded loans, repayments, and cancelled entries will appear here.',
                        )
                      else
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Column(
                            children: visibleHistory.indexed.map((entry) {
                              final idx = entry.$1;
                              final item = entry.$2;
                              final local = item.occurredAt.toLocal();
                              final dateStr = AppFormatters.isoDate(local);
                              final timeStr =
                                  '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';

                              return Column(
                                children: [
                                  if (idx > 0) const Divider(height: 1),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.directionLabel,
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                  decoration: item.isCancelled
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                                  color:
                                                      AppColors.textPrimaryOf(
                                                          context),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '$dateStr · $timeStr${item.description.isNotEmpty ? ' · ${item.description}' : ''}',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.textMutedOf(
                                                      context),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              AppFormatters.inrPaise(
                                                  item.amountPaise),
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                decoration: item.isCancelled
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                                color: item.isCancelled
                                                    ? AppColors.textMutedOf(
                                                        context)
                                                    : (item.isPaidByMe
                                                        ? AppColors.error
                                                        : AppColors.success),
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures()
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            AppStatusText(
                                              label: item.statusLabel,
                                              kind: item.isCancelled
                                                  ? AppStatusKind.rejected
                                                  : AppStatusKind.approved,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  List<_HistoryItem> _buildHistoryItems({
    required String? currentMemberId,
    required Map<String, FlatMember> memberById,
    required List<PersonalTransaction> transactions,
    required List<PersonalRepayment> repayments,
  }) {
    final items = <_HistoryItem>[];

    for (final tx in transactions) {
      if (currentMemberId != null &&
          tx.fromMemberId != currentMemberId &&
          tx.toMemberId != currentMemberId) {
        continue;
      }
      final fromName =
          memberById[tx.fromMemberId]?.fullName.split(' ').first ?? 'Flatmate';
      final toName =
          memberById[tx.toMemberId]?.fullName.split(' ').first ?? 'Flatmate';
      final isPaidByMe =
          currentMemberId != null && tx.fromMemberId == currentMemberId;
      final counterparty = isPaidByMe ? toName : fromName;
      final direction = currentMemberId == null
          ? '$fromName paid $toName'
          : (isPaidByMe ? 'You paid $toName' : '$fromName paid you');

      items.add(
        _HistoryItem(
          occurredAt: tx.occurredAt,
          counterpartyName: counterparty,
          directionLabel: direction,
          amountPaise: tx.amountPaise,
          description: tx.description?.trim() ?? '',
          statusLabel:
              tx.status == PersonalTransactionStatus.cancelled
                  ? 'CANCELLED'
                  : 'Recorded',
          isCancelled: tx.status == PersonalTransactionStatus.cancelled,
          isRepayment: false,
          isPaidByMe: isPaidByMe,
        ),
      );
    }

    for (final r in repayments) {
      if (currentMemberId != null &&
          r.fromMemberId != currentMemberId &&
          r.toMemberId != currentMemberId) {
        continue;
      }
      final fromName =
          memberById[r.fromMemberId]?.fullName.split(' ').first ?? 'Flatmate';
      final toName =
          memberById[r.toMemberId]?.fullName.split(' ').first ?? 'Flatmate';
      final isPaidByMe =
          currentMemberId != null && r.fromMemberId == currentMemberId;
      final counterparty = isPaidByMe ? toName : fromName;
      final direction = currentMemberId == null
          ? '$fromName repaid $toName'
          : (isPaidByMe ? 'You repaid $toName' : '$fromName repaid you');

      items.add(
        _HistoryItem(
          occurredAt: r.occurredAt,
          counterpartyName: counterparty,
          directionLabel: direction,
          amountPaise: r.amountPaise,
          description: r.description?.trim() ?? 'Repayment',
          statusLabel: r.status == PersonalRepaymentStatus.cancelled
              ? 'CANCELLED'
              : 'Recorded',
          isCancelled: r.status == PersonalRepaymentStatus.cancelled,
          isRepayment: true,
          isPaidByMe: isPaidByMe,
        ),
      );
    }

    items.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return items;
  }

  List<_HistoryItem> _filterHistory(List<_HistoryItem> items) {
    return switch (_historyFilter) {
      _HistoryFilter.all => items,
      _HistoryFilter.received =>
        items.where((i) => !i.isPaidByMe && !i.isCancelled).toList(),
      _HistoryFilter.paid =>
        items.where((i) => i.isPaidByMe && !i.isCancelled).toList(),
      _HistoryFilter.repayments =>
        items.where((i) => i.isRepayment).toList(),
      _HistoryFilter.cancelled =>
        items.where((i) => i.isCancelled).toList(),
    };
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textMutedOf(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimaryOf(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
