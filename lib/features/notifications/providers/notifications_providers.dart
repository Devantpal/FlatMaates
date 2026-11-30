import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/notifications_repository.dart';
import '../data/supabase_notifications_repository.dart';
import '../domain/app_notification.dart';
import '../domain/notification_delivery_service.dart';

final notificationDeliveryServiceProvider =
    Provider<NotificationDeliveryService>((ref) {
  return const InAppNotificationDelivery();
});

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = client == null ? null : ref.watch(appDatabaseProvider);
  return SupabaseNotificationsRepository(client, db);
});

final notificationsProvider =
    FutureProvider<List<AppNotification>>((ref) async {
  final res =
      await ref.watch(notificationsRepositoryProvider).getMyNotifications();
  return res.fold(
    onSuccess: (items) => items,
    onFailure: (failure) => throw failure,
  );
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsProvider).value ?? const [];
  return items.where((n) => n.isUnread).length;
});

final notificationPreferencesProvider =
    FutureProvider<NotificationPreferences>((ref) async {
  final res =
      await ref.watch(notificationsRepositoryProvider).getPreferences();
  return res.fold(
    onSuccess: (prefs) => prefs,
    onFailure: (failure) => throw failure,
  );
});

class NotificationsActionState {
  const NotificationsActionState({
    this.isSubmitting = false,
    this.failure,
  });

  final bool isSubmitting;
  final AppFailure? failure;
}

final notificationsControllerProvider =
    NotifierProvider<NotificationsController, NotificationsActionState>(
  NotificationsController.new,
);

class NotificationsController extends Notifier<NotificationsActionState> {
  @override
  NotificationsActionState build() => const NotificationsActionState();

  Future<AppNotification?> markAsRead(String notificationId) async {
    if (state.isSubmitting) return null;
    state = const NotificationsActionState(isSubmitting: true);
    final res = await ref
        .read(notificationsRepositoryProvider)
        .markAsRead(notificationId);
    return res.fold(
      onSuccess: (updated) {
        state = const NotificationsActionState();
        ref.invalidate(notificationsProvider);
        return updated;
      },
      onFailure: (failure) {
        state = NotificationsActionState(failure: failure);
        return null;
      },
    );
  }

  Future<int?> markAllAsRead() async {
    if (state.isSubmitting) return null;
    state = const NotificationsActionState(isSubmitting: true);
    final res =
        await ref.read(notificationsRepositoryProvider).markAllAsRead();
    return res.fold(
      onSuccess: (count) {
        state = const NotificationsActionState();
        ref.invalidate(notificationsProvider);
        return count;
      },
      onFailure: (failure) {
        state = NotificationsActionState(failure: failure);
        return null;
      },
    );
  }

  Future<NotificationPreferences?> updatePreferences(
    NotificationPreferences preferences,
  ) async {
    if (state.isSubmitting) return null;
    state = const NotificationsActionState(isSubmitting: true);
    final res = await ref
        .read(notificationsRepositoryProvider)
        .updatePreferences(preferences);
    return res.fold(
      onSuccess: (updated) {
        state = const NotificationsActionState();
        ref.invalidate(notificationPreferencesProvider);
        return updated;
      },
      onFailure: (failure) {
        state = NotificationsActionState(failure: failure);
        return null;
      },
    );
  }
}
