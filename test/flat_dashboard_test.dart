import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_models.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_repository.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_screen.dart';
import 'package:flatmaates/features/notifications/providers/notifications_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDashboardRepo implements FlatDashboardRepository {
  _FakeDashboardRepo(this.result);

  final Result<FlatDashboardSummary> result;

  @override
  Future<Result<FlatDashboardSummary>> getDashboardSummary(String flatId) async =>
      result;
}

FlatDashboardSummary _sampleSummary({
  int currentMonth = 1245000,
  int lastMonth = 982000,
  int avgMonth = 1085000,
  int pendingApprovals = 4,
  int sharedBalance = 150000,
  int personalNet = 85000,
  bool emptyHistory = false,
}) {
  return FlatDashboardSummary(
    flatId: 'flat-1',
    flatName: 'QA_Flat_92',
    flatStatus: 'ACTIVE',
    callerMemberId: 'm-1',
    callerRole: 'OWNER',
    activeMembersCount: 3,
    totalMembersCount: 4,
    activeMembersPreview: emptyHistory
        ? const []
        : const [
            DashboardMemberPreview(
              memberId: 'm-1',
              fullName: 'Devant',
              role: 'OWNER',
            ),
            DashboardMemberPreview(
              memberId: 'm-2',
              fullName: 'Rahul',
              role: 'MEMBER',
            ),
          ],
    currentMonthExpensePaise: emptyHistory ? 0 : currentMonth,
    lastMonthExpensePaise: emptyHistory ? 0 : lastMonth,
    averageMonthlyExpensePaise: emptyHistory ? 0 : avgMonth,
    completedMonthsCount: emptyHistory ? 0 : 3,
    monthlySeries: emptyHistory
        ? const []
        : const [
            DashboardMonthlyPoint(monthKey: '2026-10', totalPaise: 982000),
            DashboardMonthlyPoint(monthKey: '2026-11', totalPaise: 1245000),
          ],
    sharedBalancePaise: emptyHistory ? 0 : sharedBalance,
    pendingApprovalsCount: emptyHistory ? 0 : pendingApprovals,
    pendingSettlementsCount: emptyHistory ? 0 : 2,
    pendingPersonalRepaymentsCount: emptyHistory ? 0 : 1,
    finalizedStatementsCount: emptyHistory ? 0 : 1,
    personalGivenPaise: emptyHistory ? 0 : 120000,
    personalReceivedPaise: emptyHistory ? 0 : 35000,
    personalNetPaise: emptyHistory ? 0 : personalNet,
    personalOwedToYouPaise: emptyHistory ? 0 : 120000,
    personalYouOwePaise: emptyHistory ? 0 : 35000,
    recentExpenses: emptyHistory
        ? const []
        : [
            DashboardRecentExpense(
              id: 'e-1',
              description: 'Groceries',
              category: 'GROCERIES',
              amountPaise: 124000,
              occurredAt: DateTime.utc(2026, 11, 30),
              payerMemberId: 'm-1',
              payerName: 'Devant',
            ),
          ],
    recentPersonalActivity: emptyHistory
        ? const []
        : [
            DashboardRecentPersonalActivity(
              id: 'p-1',
              kind: 'TRANSACTION',
              amountPaise: 50000,
              description: 'Lunch',
              occurredAt: DateTime.utc(2026, 11, 30),
              fromMemberId: 'm-2',
              fromName: 'Rahul',
              toMemberId: 'm-1',
              toName: 'Devant',
            ),
          ],
  );
}

void main() {
  test('FlatDashboardSummary avoids division by zero when lastMonth is 0', () {
    final s = _sampleSummary(lastMonth: 0);
    expect(s.monthOverMonthChangePercent, isNull);
  });

  testWidgets('FlatDashboardScreen renders metrics, personal ledger, and recent items',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u-1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          flatDashboardRepositoryProvider
              .overrideWithValue(_FakeDashboardRepo(Success(_sampleSummary()))),
          myFlatsProvider.overrideWith((ref) async => [
                Flat(
                  id: 'flat-1',
                  name: 'QA_Flat_92',
                  status: FlatStatus.active,
                  createdBy: 'u-1',
                  createdAt: DateTime.utc(2026, 11, 1),
                  updatedAt: DateTime.utc(2026, 11, 1),
                ),
              ]),
          unreadNotificationsCountProvider.overrideWithValue(2),
        ],
        child: const MaterialApp(
          home: FlatDashboardScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('QA_Flat_92'), findsOneWidget);
    expect(find.text('₹12450.00'), findsOneWidget);
    expect(find.text('₹9820.00'), findsOneWidget);
    expect(find.text('₹10850.00'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Active Members'), 300);
    expect(find.text('3 / 4'), findsOneWidget);
    expect(find.text('Devant'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Personal Ledger (Separate from Shared)'),
      300,
    );
    expect(find.text('Personal Ledger (Separate from Shared)'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Groceries'), 300);
    expect(find.text('Groceries'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Rahul → Devant'), 300);
    expect(find.text('Rahul → Devant'), findsOneWidget);
  });

  testWidgets('FlatDashboardScreen renders empty states cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u-1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          flatDashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepo(Success(_sampleSummary(emptyHistory: true))),
          ),
          myFlatsProvider.overrideWith((ref) async => const []),
          unreadNotificationsCountProvider.overrideWithValue(0),
        ],
        child: const MaterialApp(
          home: FlatDashboardScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All caught up'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Everything is up to date'), 300);
    expect(find.text('Everything is up to date'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('No expenses yet'), 300);
    expect(find.text('No expenses yet'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('No personal activity yet'), 300);
    expect(find.text('No personal activity yet'), findsOneWidget);
  });

  testWidgets('FlatDashboardScreen renders error state without fake zeros',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u-1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          flatDashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepo(
              const Failure(NetworkError(developerMessage: 'offline')),
            ),
          ),
          myFlatsProvider.overrideWith((ref) async => const []),
          unreadNotificationsCountProvider.overrideWithValue(0),
        ],
        child: const MaterialApp(
          home: FlatDashboardScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('₹0.00'), findsNothing);
  });

  testWidgets('FlatDashboardScreen shows offline banner and More menu',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u-1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          flatDashboardRepositoryProvider.overrideWithValue(
            _FakeDashboardRepo(
              Success(_sampleSummary().copyWith(isFromCache: true)),
            ),
          ),
          myFlatsProvider.overrideWith((ref) async => const []),
          unreadNotificationsCountProvider.overrideWithValue(0),
        ],
        child: const MaterialApp(
          home: FlatDashboardScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Updated from cached data • Offline mode'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Statements'), findsOneWidget);
    expect(find.text('Notification Detection'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });
}
