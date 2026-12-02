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
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/app_states.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../settlements/domain/member_outstanding_balance_models.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import '../domain/monthly_closing_run.dart';
import '../domain/monthly_statement_models.dart';
import '../export/flat_reports_export_controller.dart';
import 'monthly_statements_provider.dart';

/// Reference Page 15: Monthly Statements screen.
class MonthlyStatementsScreen extends ConsumerStatefulWidget {
  const MonthlyStatementsScreen({
    required this.flatId,
    this.initialMonth,
    this.nowUtc,
    super.key,
  });

  final String flatId;
  final BillingMonth? initialMonth;
  final DateTime? nowUtc;

  @override
  ConsumerState<MonthlyStatementsScreen> createState() =>
      _MonthlyStatementsScreenState();
}

class _MonthlyStatementsScreenState
    extends ConsumerState<MonthlyStatementsScreen> {
  late BillingMonth _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth =
        widget.initialMonth ?? BillingMonth.fromDate(DateTime.now().toUtc());
  }

  @override
  Widget build(BuildContext context) {
    final statementsAsync = ref.watch(flatStatementsProvider(widget.flatId));
    final closingRunsAsync = ref.watch(flatClosingRunsProvider(widget.flatId));
    final membersAsync = ref.watch(flatMembersProvider(widget.flatId));
    final actionState = ref.watch(monthlyStatementsControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;
    final flat = ref.watch(flatDetailProvider(widget.flatId)).value;
    final summary = ref.watch(flatDashboardProvider(widget.flatId)).value;
    final balances =
        ref.watch(outstandingBalancesForFlatProvider(widget.flatId)).value ??
            const <MemberOutstandingBalance>[];

    final members = membersAsync.value ?? const <FlatMember>[];
    final currentMember = members
        .where((m) => m.userId == currentUserId && m.status.isActive)
        .firstOrNull;
    final canManageStatements =
        currentMember != null && currentMember.role.canManageMembers;

    final monthChoices = <BillingMonth>[
      _selectedMonth,
      _selectedMonth.previous(),
      _selectedMonth.previous().previous(),
    ];

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Statements',
      showBack: true,
      currentTab: AppNavTab.hub,
      body: statementsAsync.when(
        loading: () => const AppLoadingState(itemCount: 3),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load monthly statements.';
          return AppErrorState(
            message: msg,
            onRetry: () {
              ref.invalidate(flatStatementsProvider(widget.flatId));
              ref.invalidate(flatMembersProvider(widget.flatId));
            },
          );
        },
        data: (statements) {
          final selectedStmt = statements
              .where((s) => s.billingMonth == _selectedMonth)
              .firstOrNull;
          final closingRuns =
              closingRunsAsync.value ?? const <MonthlyClosingRun>[];
          final selectedRun = closingRuns
              .where((r) => r.billingMonth == _selectedMonth)
              .firstOrNull;

          final totalSpendPaise = selectedStmt?.totalExpense.paise ??
              summary?.currentMonthExpensePaise ??
              0;
          final closingBalPaise = summary?.sharedBalancePaise ?? 0;
          final balMap = {
            for (final b in balances) b.memberId: b.outstandingBalancePaise,
          };

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(flatStatementsProvider(widget.flatId));
              ref.invalidate(flatClosingRunsProvider(widget.flatId));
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
                  'Monthly Statements',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${flat?.name ?? summary?.flatName ?? 'Flat'} · ${_selectedMonth.value}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
                const SizedBox(height: 12),

                // Controls Row: Month Dropdown, CSV, PDF
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: AppRadius.button,
                          border: Border.all(color: AppColors.borderOf(context)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<BillingMonth>(
                            value: _selectedMonth,
                            isExpanded: true,
                            icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimaryOf(context),
                            ),
                            items: monthChoices
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(
                                      AppFormatters.monthLabel(m.value),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (m) {
                              if (m != null) {
                                setState(() => _selectedMonth = m);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        label: 'CSV',
                        icon: Icons.download_outlined,
                        variant: AppButtonVariant.secondary,
                        height: 40,
                        onPressed: selectedStmt != null
                            ? () => context.push(
                                  '/flats/${widget.flatId}/statements/${_selectedMonth.value}',
                                )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        label: 'PDF',
                        icon: Icons.print_outlined,
                        height: 40,
                        onPressed: () {
                          if (selectedStmt != null) {
                            context.push(
                              '/flats/${widget.flatId}/statements/${_selectedMonth.value}',
                            );
                          } else if (canManageStatements) {
                            ref
                                .read(
                                    monthlyStatementsControllerProvider.notifier)
                                .generateStatement(
                                  flatId: widget.flatId,
                                  billingMonth: _selectedMonth,
                                );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (actionState.failure != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorSurface,
                      borderRadius: AppRadius.input,
                      border: Border.all(color: AppColors.errorBorder),
                    ),
                    child: Text(
                      actionState.failure!.userMessage,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // 2 Summary Cards: Total Flat Spend / Closing Balance
                Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Flat Spend',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppFormatters.inrPaise(totalSpendPaise),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimaryOf(context),
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Last: ${AppFormatters.inrPaise(summary?.lastMonthExpensePaise ?? 0)}',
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Closing Balance',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppFormatters.inrPaise(
                                closingBalPaise,
                                showPlus: true,
                              ),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: closingBalPaise >= 0
                                    ? AppColors.success
                                    : AppColors.error,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              selectedStmt?.status.isFinalized == true
                                  ? 'Finalized'
                                  : 'Open cycle',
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

                // Member Distribution Card
                AppCard(
                  child: Column(
                    children: [
                      AppSectionHeader(
                        title: 'Member Distribution',
                        actionLabel: 'Individual →',
                        onAction: selectedStmt != null
                            ? () => context.push(
                                  '/flats/${widget.flatId}/statements/${_selectedMonth.value}',
                                )
                            : null,
                      ),
                      const SizedBox(height: 10),
                      if (members.isEmpty)
                        Text(
                          'No members found.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMutedOf(context),
                          ),
                        )
                      else
                        ...members.indexed.map((entry) {
                          final idx = entry.$1;
                          final m = entry.$2;
                          final bal = balMap[m.id] ?? 0;
                          final color = bal > 0
                              ? AppColors.success
                              : bal < 0
                                  ? AppColors.error
                                  : AppColors.textMutedOf(context);
                          return Column(
                            children: [
                              if (idx > 0) const Divider(height: 16),
                              InkWell(
                                onTap: () => context.push(
                                  '/flats/${widget.flatId}/members/${m.id}',
                                ),
                                child: Row(
                                  children: [
                                    AppAvatar(
                                      name: m.fullName,
                                      avatarUrl: m.avatarUrl,
                                      size: 34,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            m.fullName,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimaryOf(
                                                  context),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            m.role.dbValue,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMutedOf(
                                                  context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.inrPaise(bal,
                                          showPlus: true),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: color,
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
                            ],
                          );
                        }),
                    ],
                  ),
                ),

                // Admin Monthly Closing Controls (preserved)
                if (canManageStatements) ...[
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly Closing (${_selectedMonth.value})',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          selectedRun != null
                              ? 'Status: ${selectedRun.status.dbValue}'
                              : 'Generate or finalize this month’s immutable statement.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: selectedStmt == null
                                    ? 'Generate Statement'
                                    : 'Refresh Statement',
                                variant: AppButtonVariant.secondary,
                                height: 38,
                                isLoading: actionState.isSubmitting,
                                onPressed: () => ref
                                    .read(monthlyStatementsControllerProvider
                                        .notifier)
                                    .generateStatement(
                                      flatId: widget.flatId,
                                      billingMonth: _selectedMonth,
                                    ),
                              ),
                            ),
                            if (selectedStmt != null &&
                                !selectedStmt.status.isFinalized) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: AppButton(
                                  label: 'Finalize',
                                  height: 38,
                                  isLoading: actionState.isSubmitting,
                                  onPressed: () => ref
                                      .read(monthlyStatementsControllerProvider
                                          .notifier)
                                      .finalizeStatement(
                                        flatId: widget.flatId,
                                        billingMonth: _selectedMonth,
                                        statementId: selectedStmt.id,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Quick PDF Report Exports (Shared, Personal, Analytics)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PDF Reports (${_selectedMonth.value})',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final res = await ref
                                  .read(flatReportsExportControllerProvider
                                      .notifier)
                                  .exportSharedStatementPdf(
                                    flatId: widget.flatId,
                                    periodLabel: _selectedMonth.value,
                                  );
                              if (context.mounted && res.isFailure) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res.failureOrNull!.userMessage,
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.picture_as_pdf_outlined,
                                size: 18),
                            label: const Text('Shared PDF'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final res = await ref
                                  .read(flatReportsExportControllerProvider
                                      .notifier)
                                  .exportPersonalStatementPdf(
                                    flatId: widget.flatId,
                                    periodLabel: _selectedMonth.value,
                                  );
                              if (context.mounted && res.isFailure) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res.failureOrNull!.userMessage,
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.person_outline, size: 18),
                            label: const Text('Personal PDF'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              final res = await ref
                                  .read(flatReportsExportControllerProvider
                                      .notifier)
                                  .exportAnalyticsReportPdf(
                                    flatId: widget.flatId,
                                    periodLabel: _selectedMonth.value,
                                  );
                              if (context.mounted && res.isFailure) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res.failureOrNull!.userMessage,
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.analytics_outlined, size: 18),
                            label: const Text('Analytics PDF'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Bottom Actions: Email Settings & WhatsApp Share
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Email Settings',
                        icon: Icons.mail_outline,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => context.push(
                          '/flats/${widget.flatId}/email-settings',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'WhatsApp Share',
                        icon: Icons.chat_bubble_outline,
                        variant: AppButtonVariant.success,
                        onPressed: () => context.push(
                          '/flats/${widget.flatId}/whatsapp-share',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
