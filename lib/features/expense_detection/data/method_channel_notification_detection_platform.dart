import 'dart:io';

import 'package:flutter/services.dart';

import '../domain/android_notification_detection_platform.dart';
import '../domain/detected_notification_candidate.dart';

final class MethodChannelNotificationDetectionPlatform
    implements AndroidNotificationDetectionPlatform {
  MethodChannelNotificationDetectionPlatform([
    MethodChannel? channel,
  ]) : _channel = channel ??
            const MethodChannel('com.flatmaates.flatmaates/notification_detection');

  final MethodChannel _channel;
  VoidCallback? _onCandidateDetected;
  bool _handlerRegistered = false;

  void setOnCandidateDetected(VoidCallback? callback) {
    _onCandidateDetected = callback;
    if (!_handlerRegistered && Platform.isAndroid) {
      _handlerRegistered = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onCandidateDetected') {
          _onCandidateDetected?.call();
        }
      });
    }
  }

  @override
  Future<NotificationAccessStatus> getPermissionStatus() async {
    if (!Platform.isAndroid) {
      return NotificationAccessStatus.notAvailable;
    }
    try {
      final raw = await _channel.invokeMethod<String>('getPermissionStatus');
      return switch (raw?.toUpperCase()) {
        'ENABLED' => NotificationAccessStatus.enabled,
        'DISABLED' => NotificationAccessStatus.disabled,
        _ => NotificationAccessStatus.notAvailable,
      };
    } on MissingPluginException {
      return NotificationAccessStatus.notAvailable;
    } on PlatformException {
      return NotificationAccessStatus.notAvailable;
    }
  }

  @override
  Future<bool> openNotificationAccessSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>(
        'openNotificationAccessSettings',
      );
      return res ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> isDetectionEnabled() async {
    if (!Platform.isAndroid) return false;
    try {
      return (await _channel.invokeMethod<bool>('isDetectionEnabled')) ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> setDetectionEnabled(bool enabled) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>(
        'setDetectionEnabled',
        {'enabled': enabled},
      );
    } on PlatformException {
      // Fail safely on unsupported/disabled platform state.
    }
  }

  @override
  Future<List<Map<String, dynamic>>> drainPendingCandidates() async {
    if (!Platform.isAndroid) return const <Map<String, dynamic>>[];
    try {
      final raw = await _channel.invokeMethod<List<Object?>>(
        'drainPendingCandidates',
      );
      if (raw == null) return const <Map<String, dynamic>>[];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList(growable: false);
    } on MissingPluginException {
      return const <Map<String, dynamic>>[];
    } on PlatformException {
      return const <Map<String, dynamic>>[];
    }
  }
}
