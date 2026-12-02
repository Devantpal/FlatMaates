import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Compile-time Android/Flutter build variant.
enum BuildVariant {
  production,
  testing;

  bool get isProduction => this == BuildVariant.production;
  bool get isTesting => this == BuildVariant.testing;

  String get appDisplayName =>
      isTesting ? 'FlatMaates Test' : 'FlatMaates';

  static BuildVariant fromString(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'testing':
      case 'test':
        return BuildVariant.testing;
      case 'production':
      case 'prod':
      default:
        return BuildVariant.production;
    }
  }

  factory BuildVariant.fromDartDefine() {
    const raw = String.fromEnvironment(
      'BUILD_VARIANT',
      defaultValue: 'production',
    );
    return BuildVariant.fromString(raw);
  }
}

/// Centralized capability abstraction for Android Notification Listener.
final class DetectionCapability {
  const DetectionCapability({
    required this.variant,
    required this.isNotificationListenerAvailable,
  });

  factory DetectionCapability.forVariant(BuildVariant variant) {
    return DetectionCapability(
      variant: variant,
      isNotificationListenerAvailable: variant.isProduction,
    );
  }

  final BuildVariant variant;
  final bool isNotificationListenerAvailable;
}

final buildVariantProvider = Provider<BuildVariant>(
  (ref) => BuildVariant.fromDartDefine(),
);

final detectionCapabilityProvider = Provider<DetectionCapability>(
  (ref) => DetectionCapability.forVariant(ref.watch(buildVariantProvider)),
);
