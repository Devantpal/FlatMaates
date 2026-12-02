import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../expenses/domain/expense_draft_models.dart';
import '../../expenses/presentation/expense_drafts_providers.dart';
import '../../flat/presentation/flat_providers.dart';

/// Reference Page 6: Admin Console screen with Approval Policy and Audit Log.
class AdminConsoleScreen extends ConsumerStatefulWidget {
  const AdminConsoleScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<AdminConsoleScreen> createState() => _AdminConsoleScreenState();
}

class _AdminConsoleScreenState extends ConsumerState<AdminConsoleScreen> {
  String _policy = 'Majority Approval (>= 50%)';

  static const _policies = [
    'Individual Approval',
    'Majority Approval (>= 50%)',
    'All Participating Members',
    'Admin for Selected Categories',
  ];

  @override
  Widget build(BuildContext context) {
    final flat = ref.watch(flatDetailProvider(widget.flatId)).value;
    final drafts =
        ref.watch(flatExpenseDraftsProvider(widget.flatId)).value ??
            const <ExpenseDraft>[];

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Admin Console',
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
                    const Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Approval Policy (${flat?.name ?? 'Flat'})',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._policies.map((p) {
                  final selected = _policy == p;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () => setState(() => _policy = p),
                      borderRadius: AppRadius.input,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: AppRadius.input,
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.borderOf(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              size: 18,
                              color: selected
                                  ? AppColors.accent
                                  : AppColors.textMutedOf(context),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                p,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
                AppButton(
                  label: 'Save Policy',
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Approval policy set: $_policy')),
                    );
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
                  'Audit Log',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                if (drafts.isEmpty)
                  Text(
                    'All expense creations, approvals, and policy updates are recorded here.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMutedOf(context),
                    ),
                  )
                else
                  ...drafts.take(8).indexed.map((entry) {
                    final idx = entry.$1;
                    final d = entry.$2;
                    return Column(
                      children: [
                        if (idx > 0) const Divider(height: 16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${d.status.dbValue} · ${d.description}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Source: ${d.draftSource.dbValue} · Category: ${d.category.dbValue}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMutedOf(context),
                                ),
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
  }
}
