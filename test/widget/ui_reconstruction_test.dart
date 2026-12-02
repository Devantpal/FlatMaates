import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/analytics/presentation/analytics_screen.dart';
import 'package:flatmaates/features/analytics/presentation/budgets_screen.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/expenses/domain/expense_models.dart';
import 'package:flatmaates/features/expenses/presentation/approval_queue_screen.dart';
import 'package:flatmaates/features/expenses/presentation/expense_drafts_providers.dart';
import 'package:flatmaates/features/expenses/presentation/expenses_providers.dart';
import 'package:flatmaates/features/expenses/presentation/shared_ledger_screen.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_models.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_repository.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import 'package:flatmaates/features/hub/presentation/hub_screen.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/presentation/member_profile_screen.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flatmaates/features/notifications/providers/notifications_providers.dart';
import 'package:flatmaates/features/onboarding/presentation/onboarding_screen.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_transactions_providers.dart';
import 'package:flatmaates/features/settings/presentation/admin_console_screen.dart';
import 'package:flatmaates/features/settings/presentation/security_screen.dart';
import 'package:flatmaates/features/settlements/presentation/member_outstanding_balances_providers.dart';
import 'package:flatmaates/features/statements/presentation/email_settings_screen.dart';
import 'package:flatmaates/features/statements/presentation/whatsapp_share_screen.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

class _FakeDashRepo implements FlatDashboardRepository {
  @override
  Future<Result<FlatDashboardSummary>> getDashboardSummary(String flatId) async {
    return const Success(
      FlatDashboardSummary(
        flatId: 'f1',
        flatName: 'Koramangala 4B',
        flatStatus: 'ACTIVE',
        callerMemberId: 'm1',
        callerRole: 'ADMIN',
        activeMembersCount: 2,
        totalMembersCount: 2,
        currentMonthExpensePaise: 5209900,
        lastMonthExpensePaise: 735200,
        averageMonthlyExpensePaise: 2000000,
        completedMonthsCount: 3,
        monthlySeries: [],
        sharedBalancePaise: 5384180,
        pendingApprovalsCount: 1,
        pendingSettlementsCount: 0,
        pendingPersonalRepaymentsCount: 0,
        finalizedStatementsCount: 0,
        personalGivenPaise: 0,
        personalReceivedPaise: 0,
        personalNetPaise: 35000,
        personalOwedToYouPaise: 0,
        personalYouOwePaise: 0,
        recentExpenses: [],
        recentPersonalActivity: [],
      ),
    );
  }
}

List<Override> _baseOverrides() {
  final now = DateTime.utc(2026, 11, 29);
  return [
    authStateStreamProvider.overrideWith(
      (ref) => Stream.value(
        const AuthUser(id: 'u1', email: 'rahul@test.com', fullName: 'Rahul Verma'),
      ),
    ),
    myFlatsProvider.overrideWith((ref) async => [
          Flat(
            id: 'f1',
            name: 'Koramangala 4B',
            status: FlatStatus.active,
            createdBy: 'u1',
            createdAt: now,
            updatedAt: now,
          ),
        ]),
    flatDetailProvider.overrideWith((ref, id) async => Flat(
          id: 'f1',
          name: 'Koramangala 4B',
          status: FlatStatus.active,
          createdBy: 'u1',
          createdAt: now,
          updatedAt: now,
        )),
    flatDashboardRepositoryProvider.overrideWithValue(_FakeDashRepo()),
    unreadNotificationsCountProvider.overrideWithValue(3),
    flatMembersProvider.overrideWith((ref, id) async => [
          FlatMember(
            id: 'm1',
            flatId: 'f1',
            userId: 'u1',
            role: FlatRole.admin,
            status: MembershipStatus.active,
            joinedAt: now,
            fullName: 'Rahul Verma',
          ),
        ]),
    flatExpensesProvider.overrideWith((ref, id) async => [
          Expense(
            id: 'e1',
            flatId: 'f1',
            createdBy: 'u1',
            payerMemberId: 'm1',
            amount: const Money.fromPaise(4500000),
            description: 'November Flat Rent',
            category: ExpenseCategory.rent,
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        ]),
    flatExpenseDraftsProvider.overrideWith((ref, id) async => [
          ExpenseDraft(
            id: 'd1',
            flatId: 'f1',
            createdBy: 'u1',
            payerMemberId: 'm1',
            amount: const Money.fromPaise(148000),
            description: 'Organic Farm Fresh Vegetables',
            category: ExpenseCategory.groceries,
            draftSource: ExpenseDraftSource.manual,
            status: ExpenseDraftStatus.reviewRequired,
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        ]),
    outstandingBalancesForFlatProvider.overrideWith((ref, id) async => const []),
    personalBalancesProvider.overrideWith((ref, id) async => const []),
  ];
}

void main() {
  testWidgets('SharedLedgerScreen renders filters and bottom nav', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _baseOverrides(),
        child: const MaterialApp(home: SharedLedgerScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shared Flat Ledger'), findsOneWidget);
    expect(find.text('Approval Queue'), findsOneWidget);
    expect(find.text('+ Add Expense'), findsOneWidget);
    expect(find.text('November Flat Rent'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Hub'), findsOneWidget);
  });

  testWidgets('ApprovalQueueScreen renders policy and pending drafts', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _baseOverrides(),
        child: const MaterialApp(home: ApprovalQueueScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Approval Queue'), findsOneWidget);
    expect(find.text('Policy: majority'), findsOneWidget);
    expect(find.text('Organic Farm Fresh Vegetables'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
  });

  testWidgets('HubScreen renders 12 modules and preferences', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _baseOverrides(),
        child: const MaterialApp(home: HubScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('App Hub & Settings'), findsOneWidget);
    expect(find.text('Bills & Rent'), findsOneWidget);
    expect(find.text('Settlements'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Budgets'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Appearance'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('AnalyticsScreen and BudgetsScreen render category metrics', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _baseOverrides(),
        child: const MaterialApp(home: AnalyticsScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Flat Spend'), findsOneWidget);
    expect(find.text('Variable Spend'), findsOneWidget);
    expect(find.text('Category Share'), findsOneWidget);
    expect(find.text('Paid vs Fair Share'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _baseOverrides(),
        child: const MaterialApp(home: BudgetsScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Electricity'), 200);
    expect(find.text('Electricity'), findsOneWidget);
  });

  testWidgets('AdminConsole, Security, WhatsApp, Email, MemberProfile, Onboarding render',
      (tester) async {
    for (final screen in [
      const AdminConsoleScreen(flatId: 'f1'),
      const SecurityScreen(flatId: 'f1'),
      const WhatsAppShareScreen(flatId: 'f1'),
      const EmailSettingsScreen(flatId: 'f1'),
      const MemberProfileScreen(flatId: 'f1', memberId: 'm1'),
      const OnboardingScreen(),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(),
          child: MaterialApp(home: screen),
        ),
      );
      await tester.pumpAndSettle();
    }

    expect(find.text('Flatmates'), findsAtLeastNWidgets(1));
    expect(find.text('Get Started →'), findsOneWidget);
  });
}
