import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../statements/domain/canonical_statement_dto.dart';
import '../domain/app_notification.dart';
import '../providers/notifications_providers.dart';
import 'notification_settings_screen.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final actionState = ref.watch(notificationsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: actionState.isSubmitting
                  ? null
                  : () => ref
                      .read(notificationsControllerProvider.notifier)
                      .markAllAsRead(),
              child: const Text('Mark all read'),
            ),
          IconButton(
            tooltip: 'Notification preferences',
            icon: const Icon(Icons.tune),
            onPressed: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.push('/notifications/settings');
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationSettingsScreen(),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load notifications.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(msg, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(notificationsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No notifications yet.\nFinancial updates for your flats will appear here.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(notificationsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final n = items[index];
                return Card(
                  child: ListTile(
                    leading: Semantics(
                      label: n.isUnread ? 'Unread' : 'Read',
                      child: Icon(
                        n.isUnread ? Icons.circle : Icons.circle_outlined,
                        size: 14,
                        color: n.isUnread
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontWeight:
                            n.isUnread ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.body),
                        const SizedBox(height: 2),
                        Text(
                          StatementFormatters.formatTimestampUtc(n.createdAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    onTap: () => _handleTap(context, ref, n),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
  ) async {
    if (n.isUnread) {
      await ref
          .read(notificationsControllerProvider.notifier)
          .markAsRead(n.id);
    }
    if (!context.mounted) return;
    final route = NotificationDeepLinkResolver.resolve(n);
    if (route == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This item is no longer available.'),
        ),
      );
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(route);
    }
  }
}
