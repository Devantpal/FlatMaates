import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/app_notification.dart';
import '../providers/notifications_providers.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  NotificationPreferences? _draft;

  @override
  Widget build(BuildContext context) {
    final prefsAsync = ref.watch(notificationPreferencesProvider);
    final actionState = ref.watch(notificationsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: prefsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load notification settings.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () =>
                        ref.invalidate(notificationPreferencesProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (loaded) {
          final current = _draft ?? loaded;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Choose which informational updates you want to receive. Turning off a category does not affect your flat balances or statements.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Shared Expenses'),
                subtitle: const Text('New expenses and approvals'),
                value: current.expenseNotifications,
                onChanged: actionState.isSubmitting
                    ? null
                    : (v) => setState(
                          () => _draft = NotificationPreferences(
                            expenseNotifications: v,
                            settlementNotifications:
                                current.settlementNotifications,
                            personalTransactionNotifications:
                                current.personalTransactionNotifications,
                            personalRepaymentNotifications:
                                current.personalRepaymentNotifications,
                            statementNotifications:
                                current.statementNotifications,
                          ),
                        ),
              ),
              SwitchListTile(
                title: const Text('Settlements'),
                subtitle: const Text('Settlement requests and completions'),
                value: current.settlementNotifications,
                onChanged: actionState.isSubmitting
                    ? null
                    : (v) => setState(
                          () => _draft = NotificationPreferences(
                            expenseNotifications: current.expenseNotifications,
                            settlementNotifications: v,
                            personalTransactionNotifications:
                                current.personalTransactionNotifications,
                            personalRepaymentNotifications:
                                current.personalRepaymentNotifications,
                            statementNotifications:
                                current.statementNotifications,
                          ),
                        ),
              ),
              SwitchListTile(
                title: const Text('Personal Transactions'),
                subtitle: const Text('Personal money exchanges'),
                value: current.personalTransactionNotifications,
                onChanged: actionState.isSubmitting
                    ? null
                    : (v) => setState(
                          () => _draft = NotificationPreferences(
                            expenseNotifications: current.expenseNotifications,
                            settlementNotifications:
                                current.settlementNotifications,
                            personalTransactionNotifications: v,
                            personalRepaymentNotifications:
                                current.personalRepaymentNotifications,
                            statementNotifications:
                                current.statementNotifications,
                          ),
                        ),
              ),
              SwitchListTile(
                title: const Text('Personal Repayments'),
                subtitle: const Text('Repayments and cancellations'),
                value: current.personalRepaymentNotifications,
                onChanged: actionState.isSubmitting
                    ? null
                    : (v) => setState(
                          () => _draft = NotificationPreferences(
                            expenseNotifications: current.expenseNotifications,
                            settlementNotifications:
                                current.settlementNotifications,
                            personalTransactionNotifications:
                                current.personalTransactionNotifications,
                            personalRepaymentNotifications: v,
                            statementNotifications:
                                current.statementNotifications,
                          ),
                        ),
              ),
              SwitchListTile(
                title: const Text('Monthly Statements'),
                subtitle: const Text('Drafts and finalized statements'),
                value: current.statementNotifications,
                onChanged: actionState.isSubmitting
                    ? null
                    : (v) => setState(
                          () => _draft = NotificationPreferences(
                            expenseNotifications: current.expenseNotifications,
                            settlementNotifications:
                                current.settlementNotifications,
                            personalTransactionNotifications:
                                current.personalTransactionNotifications,
                            personalRepaymentNotifications:
                                current.personalRepaymentNotifications,
                            statementNotifications: v,
                          ),
                        ),
              ),
              if (actionState.failure != null) ...[
                const SizedBox(height: 12),
                Text(
                  actionState.failure!.userMessage,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: actionState.isSubmitting
                    ? null
                    : () async {
                        final saved = await ref
                            .read(notificationsControllerProvider.notifier)
                            .updatePreferences(current);
                        if (saved != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Notification settings saved.'),
                            ),
                          );
                          if (GoRouter.maybeOf(context) != null) {
                            context.pop();
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        }
                      },
                child: actionState.isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Preferences'),
              ),
            ],
          );
        },
      ),
    );
  }
}
