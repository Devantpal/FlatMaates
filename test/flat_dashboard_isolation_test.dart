import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_models.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_repository.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_screen.dart';
import 'package:flatmaates/features/notifications/providers/notifications_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemberRepo implements FlatDashboardRepository {
  @override
  Future<Result<FlatDashboardSummary>> getDashboardSummary(String flatId) async {
    return const Success(
      FlatDashboardSummary(
        flatId: 'f1',
        flatName: 'Member Flat',
        flatStatus: 'ACTIVE',
        callerMemberId: 'm1',
        callerRole: 'MEMBER',
        activeMembersCount: 2,
        totalMembersCount: 2,
        currentMonthExpensePaise: 0,
        lastMonthExpensePaise: 0,
        averageMonthlyExpensePaise: 0,
        completedMonthsCount: 0,
        monthlySeries: [],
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
        recentExpenses: [],
        recentPersonalActivity: [],
      ),
    );
  }
}

void main() {
  testWidgets('MEMBER role does not see OWNER/ADMIN Invite quick action',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          flatDashboardRepositoryProvider.overrideWithValue(_MemberRepo()),
          myFlatsProvider.overrideWith((ref) async => const []),
          unreadNotificationsCountProvider.overrideWithValue(0),
        ],
        child: const MaterialApp(
          home: FlatDashboardScreen(flatId: 'f1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Member Flat'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Quick Actions'), 300);
    await tester.pumpAndSettle();
    expect(find.text('Invite Flatmate'), findsNothing);
    expect(find.text('Settle'), findsOneWidget);
    expect(find.text('Personal Transaction'), findsOneWidget);
  });

  testWidgets('AuthorizationError shows safe non-technical message',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          flatDashboardRepositoryProvider.overrideWithValue(
            _ErrorRepo(const AuthorizationError(developerMessage: '42501')),
          ),
          myFlatsProvider.overrideWith((ref) async => const []),
          unreadNotificationsCountProvider.overrideWithValue(0),
        ],
        child: const MaterialApp(
          home: FlatDashboardScreen(flatId: 'other-flat'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You no longer have access to this flat.'), findsOneWidget);
    expect(find.textContaining('42501'), findsNothing);
  });
}

class _ErrorRepo implements FlatDashboardRepository {
  _ErrorRepo(this.failure);
  final AppFailure failure;

  @override
  Future<Result<FlatDashboardSummary>> getDashboardSummary(String flatId) async =>
      Failure(failure);
}
