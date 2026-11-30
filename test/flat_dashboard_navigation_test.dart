import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/security/secure_storage_service.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_models.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_repository.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_screen.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_entry_screen.dart';
import 'package:flatmaates/features/notifications/providers/notifications_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _MemStorage implements SecureStorageService {
  final Map<String, String> _m = {};
  @override
  Future<void> delete({required String key}) async => _m.remove(key);
  @override
  Future<void> deleteAll() async => _m.clear();
  @override
  Future<String?> read({required String key}) async => _m[key];
  @override
  Future<void> write({required String key, required String value}) async =>
      _m[key] = value;
}

class _FakeRepo implements FlatDashboardRepository {
  @override
  Future<Result<FlatDashboardSummary>> getDashboardSummary(String flatId) async {
    return Success(
      FlatDashboardSummary(
        flatId: flatId,
        flatName: 'Flat $flatId',
        flatStatus: 'ACTIVE',
        callerMemberId: 'm1',
        callerRole: 'OWNER',
        activeMembersCount: 2,
        totalMembersCount: 2,
        currentMonthExpensePaise: 0,
        lastMonthExpensePaise: 0,
        averageMonthlyExpensePaise: 0,
        completedMonthsCount: 0,
        monthlySeries: const [],
        sharedBalancePaise: 0,
        pendingApprovalsCount: 0,
        pendingSettlementsCount: 0,
        pendingPersonalRepaymentsCount: 0,
        finalizedStatementsCount: 0,
        personalGivenPaise: 0,
        personalReceivedPaise: 0,
        personalNetPaise: 0,
        personalOwedToYouPaise: 0,
        personalYouOwePaise: 0,
        recentExpenses: const [],
        recentPersonalActivity: const [],
      ),
    );
  }
}

void main() {
  testWidgets('Single active flat auto-navigates to /flats/:flatId/dashboard',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const FlatEntryScreen()),
        GoRoute(
          path: '/flats/:flatId/dashboard',
          builder: (_, state) =>
              FlatDashboardScreen(flatId: state.pathParameters['flatId']!),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          myFlatsProvider.overrideWith((ref) async => [
                Flat(
                  id: 'f-one',
                  name: 'Single Flat',
                  status: FlatStatus.active,
                  createdBy: 'u1',
                  createdAt: DateTime.utc(2026, 11, 1),
                  updatedAt: DateTime.utc(2026, 11, 1),
                ),
              ]),
          flatDashboardRepositoryProvider.overrideWithValue(_FakeRepo()),
          unreadNotificationsCountProvider.overrideWithValue(0),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FlatDashboardScreen), findsOneWidget);
    expect(find.text('Flat f-one'), findsOneWidget);
  });

  testWidgets('Multiple active flats show Select Flat screen', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const FlatEntryScreen()),
        GoRoute(
          path: '/flats/:flatId/dashboard',
          builder: (_, state) =>
              FlatDashboardScreen(flatId: state.pathParameters['flatId']!),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          lastSelectedFlatStorageProvider
              .overrideWithValue(LastSelectedFlatStore(_MemStorage())),
          myFlatsProvider.overrideWith((ref) async => [
                Flat(
                  id: 'f-1',
                  name: 'Flat Alpha',
                  status: FlatStatus.active,
                  createdBy: 'u1',
                  createdAt: DateTime.utc(2026, 11, 1),
                  updatedAt: DateTime.utc(2026, 11, 1),
                ),
                Flat(
                  id: 'f-2',
                  name: 'Flat Beta',
                  status: FlatStatus.active,
                  createdBy: 'u1',
                  createdAt: DateTime.utc(2026, 11, 2),
                  updatedAt: DateTime.utc(2026, 11, 2),
                ),
              ]),
          flatDashboardRepositoryProvider.overrideWithValue(_FakeRepo()),
          unreadNotificationsCountProvider.overrideWithValue(0),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select Flat'), findsOneWidget);
    expect(find.text('Flat Alpha'), findsOneWidget);
    expect(find.text('Flat Beta'), findsOneWidget);

    await tester.tap(find.text('Flat Beta'));
    await tester.pumpAndSettle();

    expect(find.byType(FlatDashboardScreen), findsOneWidget);
    expect(find.text('Flat f-2'), findsOneWidget);
  });
}
