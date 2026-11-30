import 'app_notification.dart';

/// Abstraction for notification delivery channels so the financial domain never
/// depends directly on local-notification or push-notification packages.
abstract interface class NotificationDeliveryService {
  Future<void> deliver(AppNotification notification);
}

/// In-app delivery channel (reads authoritative notifications from repository).
final class InAppNotificationDelivery implements NotificationDeliveryService {
  const InAppNotificationDelivery();

  @override
  Future<void> deliver(AppNotification notification) async {
    // In-app notifications are rendered reactively via Riverpod providers.
  }
}

/// Groundwork stub for future OS local notifications.
final class LocalNotificationDelivery implements NotificationDeliveryService {
  const LocalNotificationDelivery();

  @override
  Future<void> deliver(AppNotification notification) async {
    // Groundwork only in Phase 8; local OS plugin wiring belongs to a later phase.
  }
}

/// Groundwork stub for future Firebase Cloud Messaging push delivery.
final class FcmNotificationDelivery implements NotificationDeliveryService {
  const FcmNotificationDelivery();

  @override
  Future<void> deliver(AppNotification notification) async {
    // Groundwork only in Phase 8; FCM wiring belongs to a later phase.
  }
}
