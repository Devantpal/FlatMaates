import '../../../core/result/result.dart';
import '../domain/app_notification.dart';

abstract interface class NotificationsRepository {
  Future<Result<List<AppNotification>>> getMyNotifications();

  Future<Result<AppNotification>> markAsRead(String notificationId);

  Future<Result<int>> markAllAsRead();

  Future<Result<NotificationPreferences>> getPreferences();

  Future<Result<NotificationPreferences>> updatePreferences(
    NotificationPreferences preferences,
  );
}
