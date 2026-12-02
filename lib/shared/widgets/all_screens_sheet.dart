import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import 'app_bottom_sheet.dart';

/// Reference Page 23: All Mobile Screens index modal sheet.
Future<void> showAllScreensSheet(
  BuildContext context, {
  String? flatId,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: 'All Mobile Screens (40)',
    child: _AllScreensContent(flatId: flatId),
  );
}

class _AllScreensContent extends StatelessWidget {
  const _AllScreensContent({this.flatId});

  final String? flatId;

  @override
  Widget build(BuildContext context) {
    final fid = flatId;

    void nav(String path, {bool go = false}) {
      Navigator.of(context).pop();
      if (go) {
        context.go(path);
      } else {
        context.push(path);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ScreenGroup(
          title: 'Core Ledgers & Approvals',
          items: [
            _ScreenChip('Dashboard', selected: true, onTap: () {
              if (fid != null) nav('/flats/$fid/dashboard', go: true);
            }),
            _ScreenChip('Shared Ledger', onTap: () {
              if (fid != null) nav('/flats/$fid/shared-ledger', go: true);
            }),
            _ScreenChip('Add Expense', onTap: () {
              if (fid != null) nav('/flats/$fid/expenses/new');
            }),
            _ScreenChip('Approval Queue', onTap: () {
              if (fid != null) nav('/flats/$fid/approvals');
            }),
            _ScreenChip('Personal Ledger', onTap: () {
              if (fid != null) nav('/flats/$fid/personal-ledger', go: true);
            }),
            _ScreenChip('Add Personal Txn', onTap: () {
              if (fid != null) nav('/flats/$fid/personal-ledger/new');
            }),
          ],
        ),
        const SizedBox(height: 14),
        _ScreenGroup(
          title: 'Bills & UPI Settlements',
          items: [
            _ScreenChip('Bills Dashboard', onTap: () {
              if (fid != null) nav('/flats/$fid/utilities');
            }),
            _ScreenChip('Rent', onTap: () {
              if (fid != null) nav('/flats/$fid/utilities');
            }),
            _ScreenChip('Electricity', onTap: () {
              if (fid != null) nav('/flats/$fid/utilities');
            }),
            _ScreenChip('Wi-Fi', onTap: () {
              if (fid != null) nav('/flats/$fid/utilities');
            }),
            _ScreenChip('UPI Payment', onTap: () {
              if (fid != null) nav('/flats/$fid/settlements/new');
            }),
            _ScreenChip('Request Payment', onTap: () {
              if (fid != null) nav('/flats/$fid/settlements');
            }),
            _ScreenChip('Settlements', onTap: () {
              if (fid != null) nav('/flats/$fid/settlements');
            }),
          ],
        ),
        const SizedBox(height: 14),
        _ScreenGroup(
          title: 'Members, Statements & Sharing',
          items: [
            _ScreenChip('Members', onTap: () {
              if (fid != null) nav('/flats/$fid/members');
            }),
            _ScreenChip('Absence & Exit', onTap: () {
              if (fid != null) nav('/flats/$fid/presence');
            }),
            _ScreenChip('Invitations & QR', onTap: () {
              if (fid != null) nav('/flats/$fid/invite');
            }),
            _ScreenChip('Monthly Statement', onTap: () {
              if (fid != null) nav('/flats/$fid/statements');
            }),
            _ScreenChip('Email Settings', onTap: () {
              if (fid != null) nav('/flats/$fid/email-settings');
            }),
            _ScreenChip('WhatsApp Share', onTap: () {
              if (fid != null) nav('/flats/$fid/whatsapp-share');
            }),
          ],
        ),
        const SizedBox(height: 14),
        _ScreenGroup(
          title: 'Smart Tools, Governance & Onboarding',
          items: [
            _ScreenChip('Auto Detection', onTap: () {
              nav('/detection/candidates${fid != null ? '?flatId=$fid' : ''}');
            }),
            _ScreenChip('Notifications', onTap: () => nav(AppRoutes.notifications)),
            _ScreenChip('Analytics', onTap: () {
              if (fid != null) nav('/flats/$fid/analytics');
            }),
            _ScreenChip('Budgets', onTap: () {
              if (fid != null) nav('/flats/$fid/budgets');
            }),
            _ScreenChip('Settings', onTap: () {
              nav('/settings${fid != null ? '?flatId=$fid' : ''}');
            }),
            _ScreenChip('Security & Privacy', onTap: () {
              nav('/security${fid != null ? '?flatId=$fid' : ''}');
            }),
            _ScreenChip('Admin & Roadmap', onTap: () {
              if (fid != null) nav('/flats/$fid/admin');
            }),
            _ScreenChip('Onboarding', onTap: () => nav('/onboarding')),
            _ScreenChip('Create Flat', onTap: () => nav(AppRoutes.createFlat)),
            _ScreenChip('Join Flat', onTap: () => nav(AppRoutes.joinFlat)),
          ],
        ),
      ],
    );
  }
}

class _ScreenGroup extends StatelessWidget {
  const _ScreenGroup({required this.title, required this.items});

  final String title;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMutedOf(context),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items,
        ),
      ],
    );
  }
}

class _ScreenChip extends StatelessWidget {
  const _ScreenChip(
    this.label, {
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.borderOf(context),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ),
    );
  }
}
