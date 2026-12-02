import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/build_variant.dart';
import '../domain/detected_notification_candidate.dart';
import '../providers/expense_detection_providers.dart';

class NotificationDetectionSettingsScreen extends ConsumerStatefulWidget {
  const NotificationDetectionSettingsScreen({super.key});

  @override
  ConsumerState<NotificationDetectionSettingsScreen> createState() =>
      _NotificationDetectionSettingsScreenState();
}

class _NotificationDetectionSettingsScreenState
    extends ConsumerState<NotificationDetectionSettingsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(notificationAccessStatusProvider);
      ref.invalidate(detectionEnabledProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(detectionCapabilityProvider);
    if (!capability.isNotificationListenerAvailable) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notification Detection')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payment detection is unavailable in this Test build.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'The production FlatMaates app uses Android Notification Listener to detect supported payment notifications locally on the device.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final accessAsync = ref.watch(notificationAccessStatusProvider);
    final enabledAsync = ref.watch(detectionEnabledProvider);
    final actionState = ref.watch(expenseDetectionControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Detection'),
        actions: [
          IconButton(
            tooltip: 'Refresh permission status',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(notificationAccessStatusProvider);
              ref.invalidate(detectionEnabledProvider);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Android Notification Access',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  accessAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => const Text('Status: NOT_AVAILABLE'),
                    data: (status) {
                      final label = switch (status) {
                        NotificationAccessStatus.enabled => 'ENABLED',
                        NotificationAccessStatus.disabled => 'DISABLED',
                        NotificationAccessStatus.notAvailable =>
                          'NOT_AVAILABLE',
                      };
                      return Text(
                        'Status: $label',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'FlatMaates can read selected device notifications to help '
                    'identify possible shared expenses.\n\n'
                    '• Local-only processing: Notification content is processed '
                    'locally on your device. FlatMaates does not upload raw '
                    'notification content to the server.\n'
                    '• Revocable anytime: You can disable this anytime in '
                    'Settings or Android System Settings.\n'
                    '• You stay in control: Detection never creates expenses or '
                    'ledger entries automatically.',
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => ref
                            .read(expenseDetectionControllerProvider.notifier)
                            .openSystemSettings(),
                        icon: const Icon(Icons.settings_outlined),
                        label: const Text('Open Android Notification Access'),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          final router = GoRouter.maybeOf(context);
                          if (router != null) {
                            router.push('/detection/candidates');
                          }
                        },
                        child: const Text('Review Detected Candidates'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: enabledAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: LinearProgressIndicator(),
              ),
              error: (_, _) => const ListTile(
                title: Text('Local Capture'),
                subtitle: Text('Unavailable on this platform'),
              ),
              data: (isEnabled) => SwitchListTile(
                title: const Text('Capture Notification Candidates'),
                subtitle: const Text(
                  'When disabled, the listener ignores new notifications.',
                ),
                value: isEnabled,
                onChanged: actionState.isSubmitting
                    ? null
                    : (val) => ref
                        .read(expenseDetectionControllerProvider.notifier)
                        .setDetectionEnabled(val),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
