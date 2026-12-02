import 'package:flatmaates/core/constants/build_variant.dart';
import 'package:flatmaates/core/security/app_lock_service.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/expense_detection/presentation/detected_candidates_screen.dart';
import 'package:flatmaates/features/expense_detection/presentation/notification_detection_settings_screen.dart';
import 'package:flatmaates/features/settings/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubBiometricService implements BiometricLockService {
  @override
  Future<bool> authenticate({required String reason}) async => true;

  @override
  Future<bool> isAppLockEnabled(String userId) async => false;

  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<void> setAppLockEnabled(String userId, bool enabled) async {}
}

void main() {
  group('Phase 24 BuildVariant & DetectionCapability', () {
    test('production enables notification listener; testing disables it', () {
      final prodCap = DetectionCapability.forVariant(BuildVariant.production);
      expect(prodCap.isNotificationListenerAvailable, isTrue);
      expect(BuildVariant.production.appDisplayName, 'FlatMaates');

      final testCap = DetectionCapability.forVariant(BuildVariant.testing);
      expect(testCap.isNotificationListenerAvailable, isFalse);
      expect(BuildVariant.testing.appDisplayName, 'FlatMaates Test');
    });

    testWidgets('testing build shows unavailable explanation on detection screens without crashing', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            buildVariantProvider.overrideWithValue(BuildVariant.testing),
          ],
          child: const MaterialApp(
            home: DetectedCandidatesScreen(flatId: 'f1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Payment detection is unavailable in this Test build.'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            buildVariantProvider.overrideWithValue(BuildVariant.testing),
          ],
          child: const MaterialApp(
            home: NotificationDetectionSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Payment detection is unavailable in this Test build.'),
        findsOneWidget,
      );
    });

    testWidgets('SettingsScreen shows TEST BUILD badge only in testing variant', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            buildVariantProvider.overrideWithValue(BuildVariant.testing),
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u1', email: 'u1@test.com')),
            ),
            biometricLockServiceProvider.overrideWithValue(_StubBiometricService()),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('TEST BUILD'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            buildVariantProvider.overrideWithValue(BuildVariant.production),
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u1', email: 'u1@test.com')),
            ),
            biometricLockServiceProvider.overrideWithValue(_StubBiometricService()),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('TEST BUILD'), findsNothing);
    });
  });
}
