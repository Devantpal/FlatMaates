import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';

enum AppStatusKind {
  approved,
  verified,
  paid,
  active,
  pending,
  partial,
  unverified,
  away,
  disputed,
  rejected,
  draft,
  cancelled,
}

/// Compact semantic status indicator matching the reference UI
/// (e.g. `✓ Approved`, `⏱ Partial`, `🛡 Disputed`, `✓ Verified`, `⏱ Unverified`).
class AppStatusText extends StatelessWidget {
  const AppStatusText({
    super.key,
    required this.label,
    required this.kind,
    this.showIcon = true,
  });

  final String label;
  final AppStatusKind kind;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (kind) {
      AppStatusKind.approved ||
      AppStatusKind.verified ||
      AppStatusKind.paid ||
      AppStatusKind.active =>
        (AppColors.success, Icons.check_circle_outline),
      AppStatusKind.pending ||
      AppStatusKind.partial ||
      AppStatusKind.unverified ||
      AppStatusKind.away =>
        (AppColors.warning, Icons.schedule),
      AppStatusKind.disputed || AppStatusKind.rejected => (
          AppColors.error,
          Icons.gpp_maybe_outlined,
        ),
      AppStatusKind.draft || AppStatusKind.cancelled => (
          AppColors.neutral,
          Icons.edit_note_outlined,
        ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showIcon) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Pill filter chip matching the reference Shared Flat Ledger & Add Expense chips.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? AppColors.primary : AppColors.surfaceOf(context);
    final fg = selected ? Colors.white : AppColors.textSecondaryOf(context);
    final border = selected ? AppColors.primary : AppColors.borderOf(context);

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.chip,
        side: BorderSide(color: border, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.chip,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
