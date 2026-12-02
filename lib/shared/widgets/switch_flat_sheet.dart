import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/flat/domain/flat_models.dart';
import '../../features/flat/presentation/flat_providers.dart';
import '../../features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import 'app_bottom_sheet.dart';
import 'app_button.dart';
import 'app_card.dart';

/// Reference Page 22: Switch Flat bottom sheet.
Future<void> showSwitchFlatSheet(
  BuildContext context, {
  required String currentFlatId,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: 'Switch Flat',
    child: _SwitchFlatContent(currentFlatId: currentFlatId),
  );
}

class _SwitchFlatContent extends ConsumerWidget {
  const _SwitchFlatContent({required this.currentFlatId});

  final String currentFlatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flatsAsync = ref.watch(myFlatsProvider);
    final flats = (flatsAsync.value ?? const <Flat>[])
        .where((f) => f.status == FlatStatus.active)
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (flats.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'No active flats found.',
              style: TextStyle(color: AppColors.textMutedOf(context)),
            ),
          )
        else
          ...flats.map((flat) {
            final isCurrent = flat.id == currentFlatId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                borderColor: isCurrent ? AppColors.primary : null,
                onTap: () async {
                  Navigator.of(context).pop();
                  if (isCurrent) return;
                  final user = ref.read(authStateStreamProvider).value;
                  if (user != null) {
                    await ref
                        .read(lastSelectedFlatStorageProvider)
                        .write(user.id, flat.id);
                  }
                  ref.invalidate(flatDashboardProvider(currentFlatId));
                  if (context.mounted) {
                    context.go('/flats/${flat.id}/dashboard');
                  }
                },
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primarySubtle,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.apartment_outlined,
                        size: 18,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            flat.name,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            flat.description?.isNotEmpty == true
                                ? flat.description!
                                : 'Code ${flat.id.substring(0, flat.id.length >= 6 ? 6 : flat.id.length).toUpperCase()}',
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
                    if (isCurrent)
                      const Icon(
                        Icons.check,
                        size: 18,
                        color: AppColors.accent,
                      ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: '+ Create Flat',
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(AppRoutes.createFlat);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Join via Code',
                variant: AppButtonVariant.secondary,
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(AppRoutes.joinFlat);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
