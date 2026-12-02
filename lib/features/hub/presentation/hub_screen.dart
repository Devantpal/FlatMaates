import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flat/domain/flat_models.dart';
import '../../flat/presentation/flat_providers.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';

/// Reference Pages 5 & 28: App Hub & Settings screen.
class HubScreen extends ConsumerStatefulWidget {
  const HubScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends ConsumerState<HubScreen> {
  String _currency = 'INR';
  String _language = 'EN';

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final flats = (ref.watch(myFlatsProvider).value ?? const <Flat>[])
        .where((f) => f.status == FlatStatus.active)
        .toList();
    final members = ref.watch(flatMembersProvider(widget.flatId)).value ??
        const <FlatMember>[];
    final user = ref.watch(authStateStreamProvider).value;

    final modules = [
      (
        icon: Icons.receipt_long_outlined,
        label: 'Bills & Rent',
        onTap: () => context.push('/flats/${widget.flatId}/utilities'),
      ),
      (
        icon: Icons.check_box_outlined,
        label: 'Settlements',
        onTap: () => context.push('/flats/${widget.flatId}/settlements'),
      ),
      (
        icon: Icons.group_outlined,
        label: 'Members',
        onTap: () => context.push('/flats/${widget.flatId}/members'),
      ),
      (
        icon: Icons.description_outlined,
        label: 'Statements',
        onTap: () => context.push('/flats/${widget.flatId}/statements'),
      ),
      (
        icon: Icons.chat_bubble_outline,
        label: 'WhatsApp',
        onTap: () => context.push('/flats/${widget.flatId}/whatsapp-share'),
      ),
      (
        icon: Icons.mail_outline,
        label: 'Email Config',
        onTap: () => context.push('/flats/${widget.flatId}/email-settings'),
      ),
      (
        icon: Icons.inbox_outlined,
        label: 'Auto Detect',
        onTap: () =>
            context.push('/detection/candidates?flatId=${widget.flatId}'),
      ),
      (
        icon: Icons.bar_chart,
        label: 'Analytics',
        onTap: () => context.push('/flats/${widget.flatId}/analytics'),
      ),
      (
        icon: Icons.pie_chart_outline,
        label: 'Budgets',
        onTap: () => context.push('/flats/${widget.flatId}/budgets'),
      ),
      (
        icon: Icons.lock_outline,
        label: 'Security',
        onTap: () => context.push('/security?flatId=${widget.flatId}'),
      ),
      (
        icon: Icons.shield_outlined,
        label: 'Admin',
        onTap: () => context.push('/flats/${widget.flatId}/admin'),
      ),
      (
        icon: Icons.smartphone_outlined,
        label: 'Onboarding',
        onTap: () => context.push('/onboarding'),
      ),
      (
        icon: Icons.person_outline,
        label: 'Profile',
        onTap: () => context.push('/profile?flatId=${widget.flatId}'),
      ),
      (
        icon: Icons.tune_outlined,
        label: 'Manage Flat',
        onTap: () => context.push('/flats/${widget.flatId}/settings'),
      ),
    ];

    final currentFlatExists = flats.any((f) => f.id == widget.flatId);
    final selectedFlatId =
        currentFlatExists ? widget.flatId : (flats.isNotEmpty ? flats.first.id : null);

    final firstMemberName = user?.fullName?.split(' ').first ?? 'Rahul';

    return AppScaffold(
      flatId: widget.flatId,
      currentTab: AppNavTab.hub,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          14,
          AppSpacing.pageHorizontal,
          24,
        ),
        children: [
          Text(
            'App Hub & Settings',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Access every module, switch flat, or configure preferences',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textMutedOf(context),
            ),
          ),
          const SizedBox(height: 14),

          // 3x4 Module Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: modules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.38,
            ),
            itemBuilder: (context, index) {
              final m = modules[index];
              return AppCard(
                onTap: m.onTap,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(m.icon, size: 20, color: AppColors.accent),
                    const SizedBox(height: 7),
                    Text(
                      m.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // Settings Card
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        isDark ? Icons.dark_mode_outlined : Icons.wb_sunny_outlined,
                        size: 18,
                        color: AppColors.textSecondaryOf(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Appearance',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                            Text(
                              isDark ? 'Dark mode active' : 'Light mode active',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                        child: const Text(
                          'Switch',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.apartment_outlined,
                        size: 18,
                        color: AppColors.textSecondaryOf(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Active Flat',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      if (selectedFlatId != null)
                        _CompactDropdown<String>(
                          value: selectedFlatId,
                          items: flats
                              .map(
                                (f) => DropdownMenuItem(
                                  value: f.id,
                                  child: Text(f.name),
                                ),
                              )
                              .toList(),
                          onChanged: (fid) async {
                            if (fid == null || fid == widget.flatId) return;
                            if (user != null) {
                              await ref
                                  .read(lastSelectedFlatStorageProvider)
                                  .write(user.id, fid);
                            }
                            ref.invalidate(flatDashboardProvider(widget.flatId));
                            if (context.mounted) {
                              context.go('/flats/$fid/hub');
                            }
                          },
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.group_outlined,
                        size: 18,
                        color: AppColors.textSecondaryOf(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Active Member',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderOf(context)),
                        ),
                        child: Text(
                          members.isNotEmpty
                              ? '${members.first.fullName.split(' ').first} (${members.first.role.dbValue.toLowerCase()})'
                              : '$firstMemberName (member)',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Currency & Language',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      _CompactDropdown<String>(
                        value: _currency,
                        items: const [
                          DropdownMenuItem(value: 'INR', child: Text('INR')),
                          DropdownMenuItem(value: 'USD', child: Text('USD')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _currency = v);
                        },
                      ),
                      const SizedBox(width: 8),
                      _CompactDropdown<String>(
                        value: _language,
                        items: const [
                          DropdownMenuItem(value: 'EN', child: Text('EN')),
                          DropdownMenuItem(value: 'HI', child: Text('HI')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _language = v);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactDropdown<T> extends StatelessWidget {
  const _CompactDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          icon: const Icon(Icons.keyboard_arrow_down, size: 16),
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textPrimaryOf(context),
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
