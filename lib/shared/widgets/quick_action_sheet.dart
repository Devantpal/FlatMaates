import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../features/expense_detection/providers/expense_detection_providers.dart';
import 'app_bottom_sheet.dart';
import 'app_card.dart';

/// Reference Page 21: Quick Action bottom sheet with 6 two-column action cards.
Future<void> showQuickActionSheet(
  BuildContext context, {
  required String flatId,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: 'Quick Action',
    child: _QuickActionContent(flatId: flatId),
  );
}

class _QuickActionContent extends ConsumerWidget {
  const _QuickActionContent({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidates =
        ref.watch(detectedCandidatesProvider).value ?? const [];
    final pendingCount = candidates.length;

    final items = [
      (
        icon: Icons.account_balance_wallet_outlined,
        title: 'Shared Expense',
        subtitle: 'Split with flatmates',
        onTap: () {
          Navigator.of(context).pop();
          context.push('/flats/$flatId/expenses/new');
        },
      ),
      (
        icon: Icons.handshake_outlined,
        title: 'Personal Loan',
        subtitle: 'Member-to-member',
        onTap: () {
          Navigator.of(context).pop();
          context.push('/flats/$flatId/personal-ledger/new');
        },
      ),
      (
        icon: Icons.send_outlined,
        title: 'Pay via UPI',
        subtitle: 'Scan QR or upload proof',
        onTap: () {
          Navigator.of(context).pop();
          context.push('/flats/$flatId/settlements/new');
        },
      ),
      (
        icon: Icons.request_quote_outlined,
        title: 'Request Money',
        subtitle: 'Send reminder',
        onTap: () {
          Navigator.of(context).pop();
          context.push('/flats/$flatId/settlements');
        },
      ),
      (
        icon: Icons.bolt_outlined,
        title: 'Electricity Meter',
        subtitle: 'Log units & bill',
        onTap: () {
          Navigator.of(context).pop();
          context.push('/flats/$flatId/utilities');
        },
      ),
      (
        icon: Icons.inbox_outlined,
        title: 'Detected Inbox',
        subtitle: pendingCount > 0
            ? '$pendingCount pending import(s)'
            : 'Review detections',
        onTap: () {
          Navigator.of(context).pop();
          context.push('/detection/candidates?flatId=$flatId');
        },
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.72,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return AppCard(
          onTap: item.onTap,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 19, color: AppColors.accent),
              const SizedBox(height: 8),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMutedOf(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
