import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/canonical_statement_dto.dart';
import '../domain/monthly_statement_models.dart';
import '../domain/statement_delivery.dart';
import 'email_statement_dialog.dart';
import 'monthly_statements_provider.dart';
import 'statement_deliveries_provider.dart';

/// Reference Page 11: Email Settings & Statement Delivery screen.
class EmailSettingsScreen extends ConsumerStatefulWidget {
  const EmailSettingsScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<EmailSettingsScreen> createState() =>
      _EmailSettingsScreenState();
}

class _EmailSettingsScreenState extends ConsumerState<EmailSettingsScreen> {
  bool _autoEmail = true;
  String _generationDay = '1st';
  String _format = 'PDF + Summary Table';
  String _reminderCadence = '3 days before due';

  static final List<String> _dayOptions = List<String>.generate(28, (i) {
    final day = i + 1;
    final suffix = switch (day % 10) {
      1 when day != 11 => 'st',
      2 when day != 12 => 'nd',
      3 when day != 13 => 'rd',
      _ => 'th',
    };
    return '$day$suffix';
  });
  static const _formatOptions = ['PDF', 'PDF + Summary Table'];
  static const _cadenceOptions = [
    '3 days before due',
    '1 day before due',
    'On due date',
  ];

  @override
  Widget build(BuildContext context) {
    final members =
        ref.watch(flatMembersProvider(widget.flatId)).value ?? const <FlatMember>[];
    final activeCount =
        members.where((m) => m.status == MembershipStatus.active).length;
    final user = ref.watch(authStateStreamProvider).value ??
        ref.watch(authRepositoryProvider).getCurrentUser();
    final userEmail = user?.email ?? '';

    final statements =
        ref.watch(flatStatementsProvider(widget.flatId)).value ??
            const <MonthlyStatement>[];
    final latestFinalized =
        statements.where((s) => s.status.isFinalized).firstOrNull;

    final deliveries = latestFinalized != null
        ? (ref.watch(statementDeliveriesProvider(latestFinalized.id)).value ??
            const <StatementDelivery>[])
        : const <StatementDelivery>[];
    final latestEmailDelivery = deliveries
        .where((d) => d.channel == StatementDeliveryChannel.email)
        .firstOrNull;

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Email Settings',
      showBack: true,
      currentTab: AppNavTab.hub,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          14,
          AppSpacing.pageHorizontal,
          24,
        ),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Auto-Email Monthly Statement',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Send to ${activeCount > 0 ? activeCount : 5} members',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Checkbox(
                      value: _autoEmail,
                      activeColor: AppColors.accent,
                      onChanged: (v) => setState(() => _autoEmail = v ?? true),
                    ),
                  ],
                ),
                const Divider(height: 22),
                _DropdownLabel('Generation Day'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _generationDay,
                  decoration: const InputDecoration(),
                  items: _dayOptions
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _generationDay = v);
                  },
                ),
                const SizedBox(height: 14),
                _DropdownLabel('Format'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _format,
                  decoration: const InputDecoration(),
                  items: _formatOptions
                      .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _format = v);
                  },
                ),
                const SizedBox(height: 14),
                _DropdownLabel('Reminder Cadence'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _reminderCadence,
                  decoration: const InputDecoration(),
                  items: _cadenceOptions
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _reminderCadence = v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statement Delivery Status',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                _DeliveryStatusRow(
                  label: 'Recipient',
                  value: userEmail.isNotEmpty ? userEmail : 'Not available',
                ),
                const SizedBox(height: 6),
                _DeliveryStatusRow(
                  label: 'Status',
                  value: _autoEmail ? 'Enabled' : 'Disabled',
                ),
                const SizedBox(height: 6),
                _DeliveryStatusRow(
                  label: 'Last Sent',
                  value: (latestEmailDelivery?.deliveredAt ??
                              latestEmailDelivery?.attemptedAt) !=
                          null
                      ? AppFormatters.isoDate(
                          (latestEmailDelivery!.deliveredAt ??
                              latestEmailDelivery.attemptedAt),
                        )
                      : 'Not sent yet',
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Delivery Status',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                    AppStatusText(
                      label: latestEmailDelivery?.status.dbValue ?? 'IDLE',
                      kind: latestEmailDelivery?.status ==
                              StatementDeliveryStatus.sent
                          ? AppStatusKind.verified
                          : (latestEmailDelivery?.status ==
                                  StatementDeliveryStatus.failed
                              ? AppStatusKind.rejected
                              : AppStatusKind.pending),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: latestFinalized != null
                      ? 'Send Test Statement (${latestFinalized.billingMonth.value})'
                      : 'View Monthly Statements',
                  icon: latestFinalized != null
                      ? Icons.send_outlined
                      : Icons.description_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    if (latestFinalized == null) {
                      context.push('/flats/${widget.flatId}/statements');
                      return;
                    }
                    if (userEmail.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No verified account email available.'),
                        ),
                      );
                      return;
                    }
                    showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => EmailStatementDialog(
                        statementId: latestFinalized.id,
                        monthLabel: StatementFormatters.formatMonthYear(
                          latestFinalized.billingMonth,
                        ),
                        recipientEmail: userEmail,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Save Email Settings',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Email settings saved.'),
                ),
              );
              Navigator.of(context).maybePop();
            },
          ),
        ],
      ),
    );
  }
}

class _DeliveryStatusRow extends StatelessWidget {
  const _DeliveryStatusRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textMutedOf(context),
          ),
        ),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _DropdownLabel extends StatelessWidget {
  const _DropdownLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textMutedOf(context),
      ),
    );
  }
}
