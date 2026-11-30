import 'detected_notification_candidate.dart';

/// Platform abstraction between Flutter and the native Android
/// NotificationListenerService bridge.
abstract interface class AndroidNotificationDetectionPlatform {
  Future<NotificationAccessStatus> getPermissionStatus();

  Future<bool> openNotificationAccessSettings();

  Future<bool> isDetectionEnabled();

  Future<void> setDetectionEnabled(bool enabled);

  Future<List<Map<String, dynamic>>> drainPendingCandidates();
}
