import 'package:drift/native.dart';
import 'package:flatmaates/app/bootstrap/providers.dart';
import 'package:flatmaates/data/local/database.dart'
    hide DetectedNotificationCandidate;
import 'package:flatmaates/features/expense_detection/data/detected_candidates_repository.dart';
import 'package:flatmaates/features/expense_detection/domain/android_notification_detection_platform.dart';
import 'package:flatmaates/features/expense_detection/domain/detected_notification_candidate.dart';
import 'package:flatmaates/features/expense_detection/presentation/detected_candidates_screen.dart';
import 'package:flatmaates/features/expense_detection/presentation/notification_detection_settings_screen.dart';
import 'package:flatmaates/features/expense_detection/providers/expense_detection_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDetectionPlatform implements AndroidNotificationDetectionPlatform {
  NotificationAccessStatus status = NotificationAccessStatus.disabled;
  bool enabled = true;
  bool openedSettings = false;
  List<Map<String, dynamic>> pending = [];

  @override
  Future<NotificationAccessStatus> getPermissionStatus() async => status;

  @override
  Future<bool> openNotificationAccessSettings() async {
    openedSettings = true;
    return true;
  }

  @override
  Future<bool> isDetectionEnabled() async => enabled;

  @override
  Future<void> setDetectionEnabled(bool value) async {
    enabled = value;
  }

  @override
  Future<List<Map<String, dynamic>>> drainPendingCandidates() async {
    final copy = List<Map<String, dynamic>>.from(pending);
    pending.clear();
    return copy;
  }
}

void main() {
  group('DetectedNotificationCandidate & deduplication', () {
    test('parses valid map, bounds oversized text, and rejects malformed events', () {
      final longTitle = 'A' * 300;
      final longBody = 'B' * 800;
      final res = DetectedNotificationCandidate.fromPlatformMap({
        'id': 'cand-1',
        'packageName': 'com.example.upi',
        'notificationKey': '0|com.example.upi|1',
        'title': longTitle,
        'text': longBody,
        'postedAtMs': 1700000000000,
        'receivedAtMs': 1700000001000,
      });

      expect(res.isSuccess, isTrue);
      final c = res.valueOrNull!;
      expect(c.title.length, DetectedNotificationCandidate.maxTitleLength);
      expect(c.text.length, DetectedNotificationCandidate.maxTextLength);
      expect(c.status, DetectedCandidateStatus.detected);

      expect(
        DetectedNotificationCandidate.fromPlatformMap({
          'packageName': '',
          'postedAtMs': 1,
          'receivedAtMs': 2,
        }).isFailure,
        isTrue,
      );
      expect(
        DetectedNotificationCandidate.fromPlatformMap({
          'packageName': 'com.example.upi',
        }).isFailure,
        isTrue,
      );
    });

    test('computes deterministic dedup hash', () {
      final h1 = DetectedNotificationCandidate.computeDedupHash(
        packageName: 'com.example.upi',
        notificationKey: 'k1',
        postedAtMs: 123456,
      );
      final h2 = DetectedNotificationCandidate.computeDedupHash(
        packageName: 'com.example.upi',
        notificationKey: 'k1',
        postedAtMs: 123456,
      );
      final h3 = DetectedNotificationCandidate.computeDedupHash(
        packageName: 'com.example.upi',
        notificationKey: 'k2',
        postedAtMs: 123456,
      );
      expect(h1, h2);
      expect(h1, isNot(h3));
    });
  });

  group('DetectedCandidatesRepository & Drift v19', () {
    test('deduplicates repeated events, filters allowlist, and updates IGNORED / REVIEWED', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      expect(db.schemaVersion, 19);

      final platform = _FakeDetectionPlatform()
        ..pending = [
          {
            'id': 'c-1',
            'packageName': 'com.example.upi',
            'notificationKey': 'k1',
            'title': 'Payment notification',
            'text': 'Paid ₹200',
            'postedAtMs': 1700000000000,
            'receivedAtMs': 1700000001000,
          },
          // Duplicate of same notification with different id -> suppressed by dedupHash
          {
            'id': 'c-2',
            'packageName': 'com.example.upi',
            'notificationKey': 'k1',
            'title': 'Payment notification',
            'text': 'Paid ₹200',
            'postedAtMs': 1700000000000,
            'receivedAtMs': 1700000002000,
          },
          // Filtered out by allowlist
          {
            'id': 'c-3',
            'packageName': 'com.unrelated.game',
            'notificationKey': 'k3',
            'title': 'Game invite',
            'text': 'Play now',
            'postedAtMs': 1700000003000,
            'receivedAtMs': 1700000004000,
          },
        ];

      final repo = DetectedCandidatesRepository(
        db,
        platform,
        allowlist: const DetectionPackageAllowlist(
          allowedPackages: {'com.example.upi'},
        ),
      );

      final syncRes = await repo.syncFromPlatform();
      expect(syncRes.isSuccess, isTrue);
      expect(syncRes.valueOrNull, 1);

      var list = (await repo.getCandidates()).valueOrNull!;
      expect(list, hasLength(1));
      expect(list.single.status, DetectedCandidateStatus.detected);

      await repo.markIgnored(list.single.id);
      list = (await repo.getCandidates()).valueOrNull!;
      expect(list.single.status, DetectedCandidateStatus.ignored);

      await repo.markReviewed(list.single.id);
      list = (await repo.getCandidates()).valueOrNull!;
      expect(list.single.status, DetectedCandidateStatus.reviewed);
    });
  });

  group('Phase 9.1 Detection & Review UI', () {
    testWidgets('Settings screen shows permission state and opens Android settings',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final platform = _FakeDetectionPlatform()
        ..status = NotificationAccessStatus.disabled;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            androidNotificationDetectionPlatformProvider
                .overrideWithValue(platform),
          ],
          child: const MaterialApp(
            home: NotificationDetectionSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Status: DISABLED'), findsOneWidget);
      await tester.tap(find.text('Open Android Notification Access'));
      await tester.pumpAndSettle();
      expect(platform.openedSettings, isTrue);
    });

    testWidgets('Candidate review screen shows Ignore and Mark Reviewed only (no Create Expense)',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final platform = _FakeDetectionPlatform()
        ..pending = [
          {
            'id': 'c-ui-1',
            'packageName': 'com.google.android.apps.nbu.paisa.user',
            'notificationKey': 'k-ui-1',
            'title': 'Paid to Rahul',
            'text': '₹150.00 paid via UPI',
            'postedAtMs': 1700000000000,
            'receivedAtMs': 1700000001000,
          },
        ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            androidNotificationDetectionPlatformProvider
                .overrideWithValue(platform),
          ],
          child: const MaterialApp(home: DetectedCandidatesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Google Pay → Rahul'), findsOneWidget);
      expect(find.text('DETECTED'), findsOneWidget);
      expect(find.text('Ignore'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);

      await tester.tap(find.text('Ignore'));
      await tester.pumpAndSettle();
      expect(find.text('IGNORED'), findsOneWidget);
    });

    testWidgets('Debug test harness injects candidate and Review sheet opens with Shared & Personal actions',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final platform = _FakeDetectionPlatform();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            androidNotificationDetectionPlatformProvider
                .overrideWithValue(platform),
          ],
          child: const MaterialApp(
            home: DetectedCandidatesScreen(flatId: 'flat-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Debug: Inject Synthetic UPI Candidate'));
      await tester.pumpAndSettle();

      expect(find.text('₹10.00'), findsOneWidget);
      expect(find.text('Google Pay → Debug Merchant'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);

      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();

      expect(find.text('Review Payment'), findsOneWidget);
      expect(find.text('Personal Transaction'), findsOneWidget);
      expect(find.text('Approve as Shared'), findsOneWidget);
    });
  });
}
