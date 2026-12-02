import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/build_variant.dart';
import '../../../core/security/app_lock_gate.dart';
import '../../auth/presentation/auth_providers.dart';

/// Grouped application settings screen (Account, Security, Flat, Notifications, Detection, Data).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.flatId});

  final String? flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateStreamProvider).value;
    final lockState = ref.watch(appLockControllerProvider);
    final variant = ref.watch(buildVariantProvider);
    final theme = Theme.of(context);

    Widget sectionHeader(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
          child: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          if (variant.isTesting)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'TEST BUILD',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        children: [
          sectionHeader('Account'),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(
              (user?.fullName != null && user!.fullName!.trim().isNotEmpty)
                  ? user.fullName!
                  : 'FlatMaates User',
            ),
            subtitle: Text(user?.email ?? ''),
          ),
          const ListTile(
            leading: Icon(Icons.verified_user_outlined),
            title: Text('Authentication'),
            subtitle: Text(
              'Email & Password active • Google Sign-In deferred',
            ),
          ),
          sectionHeader('Security'),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint),
            title: const Text('App Lock (Biometric / Device PIN)'),
            subtitle: Text(
              lockState.isSupported
                  ? 'Require fingerprint, face, or device PIN on launch'
                  : 'Biometric hardware unavailable on this device',
            ),
            value: lockState.isEnabled,
            onChanged: (val) async {
              final ok = await ref
                  .read(appLockControllerProvider.notifier)
                  .setEnabled(val);
              if (!ok && context.mounted) {
                final err =
                    ref.read(appLockControllerProvider).errorMessage;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err)),
                  );
                }
              }
            },
          ),
          if (flatId != null && flatId!.isNotEmpty) ...[
            sectionHeader('Flat'),
            ListTile(
              leading: const Icon(Icons.group_outlined),
              title: const Text('Members'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/flats/$flatId/members'),
            ),
            ListTile(
              leading: const Icon(Icons.person_add_outlined),
              title: const Text('Invite members'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/flats/$flatId/invite'),
            ),
          ],
          sectionHeader('Notifications'),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notification Preferences'),
            subtitle: const Text(
              'Expense, settlement, bill, and statement reminders',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/notifications/settings'),
          ),
          sectionHeader('Detection'),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Notification Detection'),
            subtitle: const Text('Local-only Android notification access'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/detection/settings'),
          ),
          sectionHeader('Data & Privacy'),
          const ListTile(
            leading: Icon(Icons.privacy_tip_outlined),
            title: Text('Local-Only Detection Privacy'),
            subtitle: Text(
              'Raw notification text never leaves your device. Financial data is protected by PostgreSQL RLS.',
            ),
          ),
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text(
              'Sign out',
              style: TextStyle(color: theme.colorScheme.error),
            ),
            onTap: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
