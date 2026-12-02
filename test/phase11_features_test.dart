import 'package:flatmaates/app/theme/financial_colors.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/security/app_lock_gate.dart';
import 'package:flatmaates/core/security/app_lock_service.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/bills/domain/bill_instance_models.dart';
import 'package:flatmaates/features/bills/domain/bill_instances_repository.dart';
import 'package:flatmaates/features/bills/domain/recurring_bill_models.dart';
import 'package:flatmaates/features/bills/domain/recurring_bills_repository.dart';
import 'package:flatmaates/features/bills/presentation/bill_instances_providers.dart';
import 'package:flatmaates/features/bills/presentation/recurring_bills_providers.dart';
import 'package:flatmaates/features/bills/presentation/utilities_screen.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/expenses/domain/expense_models.dart';
import 'package:flatmaates/features/expenses/domain/expenses_repository.dart';
import 'package:flatmaates/features/expenses/presentation/create_expense_screen.dart';
import 'package:flatmaates/features/expenses/presentation/expenses_providers.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flatmaates/features/settings/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBiometricService implements BiometricLockService {
  _FakeBiometricService({
    this.initiallyEnabled = false,
  });

  bool initiallyEnabled;
  int authCalls = 0;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls++;
    return true;
  }

  @override
  Future<bool> isAppLockEnabled(String userId) async => initiallyEnabled;

  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<void> setAppLockEnabled(String userId, bool enabled) async {
    initiallyEnabled = enabled;
  }
}

class _FakeManualExpenseRepo implements ExpensesRepository {
  int manualCalls = 0;
  Money? lastAmount;
  List<String>? lastSplitIds;

  @override
  Future<Result<void>> cancelExpense({
    required String expenseId,
    String? reason,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<Expense>> createManualExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  }) async {
    manualCalls++;
    lastAmount = amount;
    lastSplitIds = splitMemberIds;
    final now = DateTime.utc(2026, 12, 1);
    return Success(
      Expense(
        id: 'exp-1',
        flatId: flatId,
        createdBy: 'u1',
        payerMemberId: payerMemberId,
        amount: amount,
        description: description,
        category: category,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<Result<Expense>> approveDetectedExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  }) =>
      createManualExpenseEqualSplit(
        flatId: flatId,
        amount: amount,
        description: description,
        category: category,
        payerMemberId: payerMemberId,
        splitMemberIds: splitMemberIds,
        occurredAt: occurredAt,
      );

  @override
  Future<Result<Expense>> createOfficialExpense({
    required String flatId,
    String? paymentEventId,
    String? billInstanceId,
    String? payerMemberId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required DateTime occurredAt,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<Expense>> createOfficialExpenseFromApprovedDraft({
    required String draftId,
    String? payerMemberId,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<List<Expense>>> getFlatExpenses(String flatId) async =>
      const Success([]);
}

class _FakeBillsRepo implements RecurringBillsRepository {
  @override
  Future<Result<RecurringBill>> createBill({
    required String flatId,
    required String name,
    required BillCategory category,
    required Money expectedAmount,
    BillFrequency frequency = BillFrequency.monthly,
    required int dueDay,
    int reminderDaysBefore = 3,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<List<RecurringBill>>> getFlatBills(String flatId) async {
    final now = DateTime.utc(2026, 12, 1);
    return Success([
      RecurringBill(
        id: 'rb-1',
        flatId: flatId,
        name: 'BESCOM Electricity',
        category: BillCategory.electricity,
        expectedAmount: const Money.fromPaise(184000),
        frequency: BillFrequency.monthly,
        dueDay: 5,
        active: true,
        createdBy: 'u1',
        createdAt: now,
        updatedAt: now,
      ),
    ]);
  }

  @override
  Future<Result<RecurringBill>> setBillActive({
    required String billId,
    required bool active,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<RecurringBill>> updateBill({
    required String billId,
    String? name,
    BillCategory? category,
    Money? expectedAmount,
    BillFrequency? frequency,
    int? dueDay,
    int? reminderDaysBefore,
    bool? active,
  }) =>
      throw UnimplementedError();
}

class _FakeInstancesRepo implements BillInstancesRepository {
  int markPaidWithExpenseCalls = 0;

  @override
  Future<Result<BillInstance>> createBillInstance({
    required String flatId,
    required String recurringBillId,
    required DateTime billingMonth,
    required Money expectedAmount,
    required DateTime dueDate,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<List<BillInstance>>> getFlatBillInstances(
    String flatId, {
    DateTime? billingMonth,
  }) async {
    final now = DateTime.utc(2026, 12, 1);
    return Success([
      BillInstance(
        id: 'bi-1',
        flatId: flatId,
        recurringBillId: 'rb-1',
        billingMonth: DateTime.utc(2026, 12, 1),
        expectedAmount: const Money.fromPaise(184000),
        dueDate: DateTime.utc(2026, 12, 5),
        status: BillInstanceStatus.pending,
        createdBy: 'u1',
        createdAt: now,
        updatedAt: now,
      ),
    ]);
  }

  @override
  Future<Result<BillInstance>> markPaid({
    required String instanceId,
    required Money actualAmount,
    DateTime? paidAt,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> markPaidWithExpense({
    required String instanceId,
    required Money actualAmount,
    String? payerMemberId,
    DateTime? paidAt,
  }) async {
    markPaidWithExpenseCalls++;
    return const Success<void>(null);
  }

  @override
  Future<Result<BillInstance>> updateStatus({
    required String instanceId,
    required BillInstanceStatus status,
  }) =>
      throw UnimplementedError();
}

List<FlatMember> _twoMembers() {
  final now = DateTime.utc(2026, 12, 1);
  return [
    FlatMember(
      id: 'm1',
      flatId: 'f1',
      userId: 'u1',
      role: FlatRole.owner,
      status: MembershipStatus.active,
      joinedAt: now,
      fullName: 'Devant',
    ),
    FlatMember(
      id: 'm2',
      flatId: 'f1',
      userId: 'u2',
      role: FlatRole.member,
      status: MembershipStatus.active,
      joinedAt: now,
      fullName: 'Rahul',
    ),
  ];
}

void main() {
  test('FinancialColors enforces Debit=Green and Credit=Red', () {
    expect(FinancialColors.debit.g, greaterThan(FinancialColors.debit.r));
    expect(FinancialColors.credit.r, greaterThan(FinancialColors.credit.g));
  });

  testWidgets('CreateExpenseScreen computes preview and posts manual equal split',
      (tester) async {
    final repo = _FakeManualExpenseRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          flatMembersProvider.overrideWith((ref, id) async => _twoMembers()),
          expensesRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: CreateExpenseScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Groceries',
    );
    await tester.enterText(
      find.byType(TextFormField).first,
      '1000',
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('₹500'), findsWidgets);

    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit Expense'));
    await tester.pumpAndSettle();

    expect(repo.manualCalls, 1);
    expect(repo.lastAmount, const Money.fromPaise(100000));
    expect(repo.lastSplitIds, hasLength(2));
  });

  testWidgets('UtilitiesScreen shows per-member share and marks paid with expense',
      (tester) async {
    final instRepo = _FakeInstancesRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          flatMembersProvider.overrideWith((ref, id) async => _twoMembers()),
          recurringBillsRepositoryProvider.overrideWithValue(_FakeBillsRepo()),
          billInstancesRepositoryProvider.overrideWithValue(instRepo),
        ],
        child: const MaterialApp(home: UtilitiesScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('BESCOM Electricity'), findsOneWidget);
    expect(find.text('₹1,840'), findsOneWidget);

    await tester.tap(find.text('Draft Bill'));
    await tester.pumpAndSettle();

    expect(instRepo.markPaidWithExpenseCalls, 1);
  });

  testWidgets('AppLockGate locks when enabled and unlocks on biometric auth',
      (tester) async {
    final bio = _FakeBiometricService(initiallyEnabled: true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          biometricLockServiceProvider.overrideWithValue(bio),
        ],
        child: const MaterialApp(
          home: AppLockGate(child: Scaffold(body: Text('Unlocked Content'))),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(bio.authCalls, 1);
    expect(find.text('FlatMaates Locked'), findsNothing);
    expect(find.text('Unlocked Content'), findsOneWidget);
  });

  testWidgets('SettingsScreen renders grouped sections', (tester) async {
    final bio = _FakeBiometricService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateStreamProvider.overrideWith(
            (ref) => Stream.value(
              const AuthUser(id: 'u1', email: 'a@b.com', fullName: 'Devant'),
            ),
          ),
          biometricLockServiceProvider.overrideWithValue(bio),
        ],
        child: const MaterialApp(home: SettingsScreen(flatId: 'f1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('App Lock (Biometric / Device PIN)'), findsOneWidget);
    expect(find.text('Flat'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Detection'), 200);
    expect(find.text('Detection'), findsOneWidget);
  });
}
