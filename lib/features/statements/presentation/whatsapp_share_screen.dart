import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import '../../settlements/domain/member_outstanding_balance_models.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';

/// Reference Page 16: WhatsApp Share formatted summary preview.
class WhatsAppShareScreen extends ConsumerWidget {
  const WhatsAppShareScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flat = ref.watch(flatDetailProvider(flatId)).value;
    final summary = ref.watch(flatDashboardProvider(flatId)).value;
    final members =
        ref.watch(flatMembersProvider(flatId)).value ?? const <FlatMember>[];
    final balances = ref.watch(outstandingBalancesForFlatProvider(flatId)).value ??
        const <MemberOutstandingBalance>[];

    final flatName = flat?.name ?? summary?.flatName ?? 'FlatMaates Flat';
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final totalSpend =
        AppFormatters.inrPaise(summary?.currentMonthExpensePaise ?? 0);

    final balMap = {
      for (final b in balances) b.memberId: b.outstandingBalancePaise,
    };
    final lines = members.map((m) {
      final paise = balMap[m.id] ?? 0;
      if (paise > 0) {
        return '• ${m.fullName}: receives ${AppFormatters.inrPaise(paise)}';
      } else if (paise < 0) {
        return '• ${m.fullName}: owes ${AppFormatters.inrPaise(paise.abs())}';
      }
      return '• ${m.fullName}: all square (₹0)';
    }).join('\n');

    final message = '*Flatmates Summary — $flatName ($monthKey)*\n\n'
        'Total Spend: $totalSpend\n\n'
        '${lines.isEmpty ? '• No balances recorded yet' : lines}';

    return AppScaffold(
      flatId: flatId,
      title: 'WhatsApp Share',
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
                Text(
                  'Formatted WhatsApp Message',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariantOf(context),
                    borderRadius: AppRadius.input,
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: SelectableText(
                    message,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      fontFamily: 'monospace',
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Copy',
                  icon: Icons.copy_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: message));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Summary copied to clipboard.'),
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Share Now',
                  icon: Icons.chat_bubble_outline,
                  variant: AppButtonVariant.success,
                  onPressed: () => Share.share(message),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const InfoBannerCard(
            title: 'Official WhatsApp Scope',
            description:
                'Opens WhatsApp with a preformatted summary. Automated group messaging requires the official WhatsApp Business API.',
          ),
        ],
      ),
    );
  }
}
