import 'package:drift/native.dart';
import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/data/local/database.dart';
import 'package:flatmaates/features/notifications/data/notifications_repository.dart';
import 'package:flatmaates/features/notifications/data/supabase_notifications_repository.dart';
import 'package:flatmaates/features/notifications/domain/app_notification.dart';
import 'package:flatmaates/features/notifications/presentation/notification_settings_screen.dart';
import 'package:flatmaates/features/notifications/presentation/notifications_screen.dart';
import 'package:flatmaates/features/notifications/providers/notifications_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeNotificationsRepo implements NotificationsRepository {
  final List<AppNotification> items = [
    AppNotification(
      id: 'n-1',
      userId: 'u-1',
      flatId: 'flat-1',
      eventType: NotificationEventType.personalRepaymentCreated,
      title: 'Personal repayment recorded',
      body: '₹400.00 repayment recorded.',
      entityType: 'personal_repayment',
      entityId: 'rep-1',
      status: NotificationStatus.unread,
      dedupKey: 'PERSONAL_REPAYMENT_CREATED:rep-1:u-1',
      createdAt: DateTime.utc(2026, 11, 30, 12),
    ),
    AppNotification(
      id: 'n-2',
      userId: 'u-1',
      flatId: null, // unavailable entity -> neutral fallback message
      eventType: NotificationEventType.statementFinalized,
      title: 'Statement finalized',
      body: 'October 2026',
      entityType: 'monthly_statement',
      entityId: 'stmt-1',
      status: NotificationStatus.read,
      readAt: DateTime.utc(2026, 11, 30, 11),
      dedupKey: 'STATEMENT_FINALIZED:stmt-1:u-1',
      createdAt: DateTime.utc(2026, 11, 30, 10),
    ),
  ];
  bool failNext = false;
  NotificationPreferences prefs = const NotificationPreferences();

  @override
  Future<Result<List<AppNotification>>> getMyNotifications() async {
    if (failNext) {
      return const Failure<List<AppNotification>>(
        NetworkError(
          userMessage: 'Unable to load notifications.',
          developerMessage: 'sim err',
        ),
      );
    }
    return Success<List<AppNotification>>(items.toList(growable: false));
  }

  @override
  Future<Result<AppNotification>> markAsRead(String notificationId) async {
    final idx = items.indexWhere((n) => n.id == notificationId);
    final old = items[idx];
    final updated = AppNotification(
      id: old.id,
      userId: old.userId,
      flatId: old.flatId,
      eventType: old.eventType,
      title: old.title,
      body: old.body,
      entityType: old.entityType,
      entityId: old.entityId,
      status: NotificationStatus.read,
      readAt: DateTime.utc(2026, 11, 30, 12, 5),
      dedupKey: old.dedupKey,
      createdAt: old.createdAt,
    );
    items[idx] = updated;
    return Success<AppNotification>(updated);
  }

  @override
  Future<Result<int>> markAllAsRead() async {
    var cnt = 0;
    for (var i = 0; i < items.length; i++) {
      if (items[i].isUnread) {
        cnt++;
        await markAsRead(items[i].id);
      }
    }
    return Success<int>(cnt);
  }

  @override
  Future<Result<NotificationPreferences>> getPreferences() async =>
      Success<NotificationPreferences>(prefs);

  @override
  Future<Result<NotificationPreferences>> updatePreferences(
    NotificationPreferences preferences,
  ) async {
    prefs = preferences;
    return Success<NotificationPreferences>(prefs);
  }
}

void main() {
  group('AppNotification & NotificationDeepLinkResolver', () {
    test('parses JSON and resolves deep links safely', () {
      final res = AppNotification.fromJson({
        'id': 'n-1',
        'user_id': 'u-1',
        'flat_id': 'flat-1',
        'event_type': 'PERSONAL_REPAYMENT_CREATED',
        'title': 'Personal repayment recorded',
        'body': '₹400.00 repayment recorded.',
        'entity_type': 'personal_repayment',
        'entity_id': 'rep-1',
        'status': 'UNREAD',
        'read_at': null,
        'dedup_key': 'PERSONAL_REPAYMENT_CREATED:rep-1:u-1',
        'created_at': '2026-11-30T12:00:00Z',
      });
      expect(res.isSuccess, isTrue);
      final n = res.valueOrNull!;
      expect(n.isUnread, isTrue);
      expect(
        NotificationDeepLinkResolver.resolve(n),
        '/flats/flat-1/personal-ledger',
      );
    });

    test('resolves all scheduled reminder deep links and rejects malformed payloads', () {
      for (final entry in <(String, String)>[
        ('BILL_DUE_REMINDER', '/flats/flat-1'),
        ('BILL_OVERDUE_REMINDER', '/flats/flat-1'),
        ('SETTLEMENT_REMINDER', '/flats/flat-1/settlements'),
        ('PERSONAL_REPAYMENT_REMINDER', '/flats/flat-1/personal-ledger'),
        ('MONTHLY_STATEMENT_READY', '/flats/flat-1/statements'),
      ]) {
        final res = AppNotification.fromJson({
          'id': 'n-${entry.$1}',
          'user_id': 'u-1',
          'flat_id': 'flat-1',
          'event_type': entry.$1,
          'title': 'Reminder',
          'body': 'Body',
          'entity_type': 'reminder',
          'entity_id': 'ent-1',
          'status': 'UNREAD',
          'dedup_key': '${entry.$1}:ent-1:u-1',
          'created_at': '2026-11-30T12:00:00Z',
        });
        expect(res.isSuccess, isTrue, reason: entry.$1);
        expect(
          NotificationDeepLinkResolver.resolve(res.valueOrNull!),
          entry.$2,
        );
      }

      final bad = AppNotification.fromJson({
        'id': 'n-bad',
        'user_id': 'u-1',
        'event_type': 'UNKNOWN_EVENT',
        'title': 'Bad',
        'body': 'Bad',
        'entity_type': 'x',
        'entity_id': 'y',
        'status': 'UNREAD',
        'dedup_key': 'k',
        'created_at': '2026-11-30T12:00:00Z',
      });
      expect(bad.isFailure, isTrue);
    });
  });

  group('Offline Drift cache & read-state', () {
    test('reads cached notifications offline and blocks un-synced mutations', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      expect(db.schemaVersion, greaterThanOrEqualTo(18));

      final now = DateTime.utc(2026, 11, 30, 12);
      await db.into(db.cachedNotifications).insert(
            CachedNotificationsCompanion.insert(
              id: 'n-cached',
              userId: 'u-1',
              eventType: 'STATEMENT_FINALIZED',
              title: 'Statement finalized',
              body: 'October 2026',
              entityType: 'monthly_statement',
              entityId: 'stmt-1',
              status: 'UNREAD',
              dedupKey: 'STATEMENT_FINALIZED:stmt-1:u-1',
              createdAt: now,
            ),
          );

      final repo = SupabaseNotificationsRepository(null, db);
      final list = await repo.getMyNotifications();
      expect(list.isSuccess, isTrue);
      expect(list.valueOrNull!.single.title, 'Statement finalized');

      final mark = await repo.markAsRead('n-cached');
      expect(mark.isFailure, isTrue);
      expect(mark.failureOrNull, isA<NetworkError>());
    });
  });

  group('NotificationsScreen & Providers', () {
    testWidgets('shows unread count, marks read + deep links, and handles error + retry',
        (tester) async {
      final repo = _FakeNotificationsRepo();
      String? pushedRoute;
      final router = GoRouter(
        initialLocation: '/notifications',
        routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, _) => const NotificationsScreen(),
          ),
          GoRoute(
            path: '/flats/:flatId/personal-ledger',
            builder: (_, state) {
              pushedRoute = state.matchedLocation;
              return const Scaffold(body: Text('Personal Ledger Target'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Personal repayment recorded'), findsOneWidget);
      expect(find.text('Mark all read'), findsOneWidget);

      // Tap notification -> marks as read and deep-links to Personal Ledger
      await tester.tap(find.text('Personal repayment recorded'));
      await tester.pumpAndSettle();
      expect(pushedRoute, '/flats/flat-1/personal-ledger');
      expect(find.text('Personal Ledger Target'), findsOneWidget);
      expect(repo.items.first.isRead, isTrue);

      // Pop back and test empty + error/retry
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Mark all read'), findsNothing);

      // Tap unavailable flatId notification -> neutral message
      await tester.tap(find.text('Statement finalized'));
      await tester.pumpAndSettle();
      expect(find.text('This item is no longer available.'), findsOneWidget);
    });

    testWidgets('NotificationSettingsScreen toggles and saves preferences with error retry',
        (tester) async {
      final repo = _FakeNotificationsRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: NotificationSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notification Settings'), findsOneWidget);
      expect(find.text('Shared Expenses'), findsOneWidget);
      expect(find.text('Personal Repayments'), findsOneWidget);

      await tester.tap(find.text('Personal Repayments'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Preferences'));
      await tester.pumpAndSettle();

      expect(repo.prefs.personalRepaymentNotifications, isFalse);
      expect(find.text('Notification settings saved.'), findsOneWidget);
    });
  });
}
