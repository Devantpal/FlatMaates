import 'dart:async';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/auth/domain/auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/members/domain/members_repository.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flatmaates/features/statements/data/monthly_statements_repository.dart';
import 'package:flatmaates/features/statements/data/statement_deliveries_repository.dart';
import 'package:flatmaates/features/statements/domain/monthly_closing_run.dart';
import 'package:flatmaates/features/statements/domain/monthly_statement_models.dart';
import 'package:flatmaates/features/statements/domain/statement_delivery.dart';
import 'package:flatmaates/features/statements/export/statement_share_service.dart';
import 'package:flatmaates/features/statements/presentation/monthly_statement_detail_screen.dart';
import 'package:flatmaates/features/statements/presentation/monthly_statements_provider.dart';
import 'package:flatmaates/features/statements/presentation/monthly_statements_screen.dart';
import 'package:flatmaates/features/statements/presentation/statement_deliveries_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this.userId);
  final String userId;
  final _ctrl = StreamController<AuthUser?>.broadcast();

  AuthUser get _user => AuthUser(
        id: userId,
        email: '$userId@flatmaates.test',
        fullName: 'User $userId',
      );

  @override
  AuthUser? getCurrentUser() => _user;

  @override
  Stream<AuthUser?> authStateChanges() => _ctrl.stream;

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async =>
      Success<AuthUser>(_user);

  @override
  Future<Result<void>> signInWithGoogle() async => const Success<void>(null);

  @override
  Future<Result<AuthUser>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async =>
      Success<AuthUser>(_user);

  @override
  Future<Result<void>> signOut() async => const Success<void>(null);

  void dispose() => _ctrl.close();
}

class _FakeMembersRepo implements MembersRepository {
  @override
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId) async {
    return Success<List<FlatMember>>([
      FlatMember(
        id: 'm-owner',
        flatId: flatId,
        userId: 'u-owner',
        role: FlatRole.owner,
        status: MembershipStatus.active,
        joinedAt: DateTime.utc(2026, 1, 1),
        fullName: 'Owner B',
      ),
      FlatMember(
        id: 'm-member',
        flatId: flatId,
        userId: 'u-member',
        role: FlatRole.member,
        status: MembershipStatus.active,
        joinedAt: DateTime.utc(2026, 1, 1),
        fullName: 'Member A',
      ),
    ]);
  }

  @override
  Future<Result<FlatMember>> changeMemberRole({
    required String memberId,
    required FlatRole newRole,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> leaveFlat(String flatId) => throw UnimplementedError();

  @override
  Future<Result<void>> removeMember(String memberId) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> transferOwnership({
    required String flatId,
    required String targetMemberId,
  }) =>
      throw UnimplementedError();
}

class _FakeStatementsUiRepo implements MonthlyStatementsRepository {
  final Map<String, MonthlyStatementDetail> _items = {};
  final Map<String, MonthlyClosingRun> _runs = {};
  bool failNextClose = false;

  @override
  Future<Result<List<MonthlyStatement>>> listStatementsForFlat(
    String flatId,
  ) async {
    return Success<List<MonthlyStatement>>(
      _items.values.map((d) => d.statement).toList(),
    );
  }

  @override
  Future<Result<MonthlyStatementDetail?>> getStatementDetail({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    return Success<MonthlyStatementDetail?>(_items[billingMonth.value]);
  }

  @override
  Future<Result<MonthlyStatement>> generateStatement({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    final stmt = MonthlyStatement(
      id: 'stmt-${billingMonth.value}',
      flatId: flatId,
      billingMonth: billingMonth,
      periodStartAt: billingMonth.periodStartUtc,
      periodEndAt: billingMonth.periodEndUtc,
      status: StatementStatus.draft,
      generatedAt: DateTime.utc(2026, 12, 1),
      generatedBy: 'u-owner',
      totalExpensePaise: 140000,
      totalCreditsPaise: 140000,
      totalDebitsPaise: 140000,
      totalCompletedSettlementPaise: 30000,
      totalPendingSettlementPaise: 20000,
      totalCancelledSettlementPaise: 15000,
      closingNetBalancePaise: 0,
    );
    _items[billingMonth.value] = MonthlyStatementDetail(
      statement: stmt,
      categories: [
        StatementCategorySummary(
          id: 'cat-1',
          statementId: stmt.id,
          flatId: flatId,
          category: ExpenseCategory.electricity,
          totalPaise: 140000,
          expenseCount: 2,
        ),
      ],
      members: [
        StatementMemberSummary(
          id: 'mem-1',
          statementId: stmt.id,
          flatId: flatId,
          memberId: 'm-owner',
          totalPaidPaise: 140000,
          totalSharePaise: 70000,
          netPositionPaise: 70000,
          settlementPaidPaise: 0,
          settlementReceivedPaise: 30000,
          closingOutstandingPaise: 40000,
        ),
        StatementMemberSummary(
          id: 'mem-2',
          statementId: stmt.id,
          flatId: flatId,
          memberId: 'm-member',
          totalPaidPaise: 0,
          totalSharePaise: 70000,
          netPositionPaise: -70000,
          settlementPaidPaise: 30000,
          settlementReceivedPaise: 0,
          closingOutstandingPaise: -40000,
        ),
      ],
    );
    return Success<MonthlyStatement>(stmt);
  }

  @override
  Future<Result<MonthlyStatement>> finalizeStatement({
    required String statementId,
  }) async {
    final entry =
        _items.entries.where((e) => e.value.statement.id == statementId).first;
    final old = entry.value.statement;
    final finalized = MonthlyStatement(
      id: old.id,
      flatId: old.flatId,
      billingMonth: old.billingMonth,
      periodStartAt: old.periodStartAt,
      periodEndAt: old.periodEndAt,
      status: StatementStatus.finalized,
      generatedAt: old.generatedAt,
      generatedBy: old.generatedBy,
      finalizedAt: DateTime.utc(2026, 12, 2),
      finalizedBy: 'u-owner',
      totalExpensePaise: old.totalExpensePaise,
      totalCreditsPaise: old.totalCreditsPaise,
      totalDebitsPaise: old.totalDebitsPaise,
      totalCompletedSettlementPaise: old.totalCompletedSettlementPaise,
      totalPendingSettlementPaise: old.totalPendingSettlementPaise,
      totalCancelledSettlementPaise: old.totalCancelledSettlementPaise,
      closingNetBalancePaise: old.closingNetBalancePaise,
    );
    _items[entry.key] = MonthlyStatementDetail(
      statement: finalized,
      categories: entry.value.categories,
      members: entry.value.members,
    );
    return Success<MonthlyStatement>(finalized);
  }

  @override
  Future<Result<List<MonthlyClosingRun>>> listClosingRunsForFlat(
    String flatId,
  ) async =>
      Success<List<MonthlyClosingRun>>(_runs.values.toList());

  @override
  Future<Result<MonthlyClosingRun>> closeFlatMonth({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    if (failNextClose) {
      final failed = MonthlyClosingRun(
        id: 'run-${billingMonth.value}',
        flatId: flatId,
        billingMonth: billingMonth,
        periodStartAt: billingMonth.periodStartUtc,
        periodEndAt: billingMonth.periodEndUtc,
        status: MonthlyClosingStatus.failed,
        executionContext: 'MANUAL',
        attemptCount: (_runs[billingMonth.value]?.attemptCount ?? 0) + 1,
        failureReason: 'Reconciliation check failed',
        completedAt: DateTime.utc(2026, 12, 1),
      );
      _runs[billingMonth.value] = failed;
      return Success<MonthlyClosingRun>(failed);
    }

    final draft = (await generateStatement(
      flatId: flatId,
      billingMonth: billingMonth,
    ))
        .valueOrNull!;
    final finalized =
        (await finalizeStatement(statementId: draft.id)).valueOrNull!;
    final run = MonthlyClosingRun(
      id: 'run-${billingMonth.value}',
      flatId: flatId,
      billingMonth: billingMonth,
      periodStartAt: billingMonth.periodStartUtc,
      periodEndAt: billingMonth.periodEndUtc,
      statementId: finalized.id,
      status: MonthlyClosingStatus.finalized,
      executionContext: 'MANUAL',
      attemptCount: (_runs[billingMonth.value]?.attemptCount ?? 0) + 1,
      completedAt: DateTime.utc(2026, 12, 1),
    );
    _runs[billingMonth.value] = run;
    return Success<MonthlyClosingRun>(run);
  }
}

void main() {
  testWidgets('MonthlyStatementsScreen supports month selection and OWNER generate/finalize', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo('u-owner');
    final membersRepo = _FakeMembersRepo();
    final stmtRepo = _FakeStatementsUiRepo();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
        ],
        child: MaterialApp(
          home: MonthlyStatementsScreen(
            flatId: 'flat-1',
            initialMonth: BillingMonth.of(2026, 11),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-11'), findsOneWidget);
    expect(find.text('No statement generated for 2026-11'), findsOneWidget);
    expect(find.text('Generate Statement'), findsOneWidget);

    await tester.tap(find.text('Generate Statement'));
    await tester.pumpAndSettle();

    expect(find.text('Statement 2026-11'), findsOneWidget);
    expect(find.text('DRAFT'), findsWidgets);
    expect(find.text('Finalize'), findsOneWidget);

    await tester.tap(find.text('Finalize'));
    await tester.pumpAndSettle();

    expect(find.text('FINALIZED'), findsWidgets);
    expect(find.text('Finalize'), findsNothing);
  });

  testWidgets('MonthlyStatementDetailScreen renders categories, member summary, and finalized lock', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo('u-member');
    final membersRepo = _FakeMembersRepo();
    final stmtRepo = _FakeStatementsUiRepo();
    addTearDown(authRepo.dispose);

    final nov = BillingMonth.of(2026, 11);
    final draft = (await stmtRepo.generateStatement(
      flatId: 'flat-1',
      billingMonth: nov,
    ))
        .valueOrNull!;
    await stmtRepo.finalizeStatement(statementId: draft.id);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
        ],
        child: MaterialApp(
          home: MonthlyStatementDetailScreen(
            flatId: 'flat-1',
            billingMonth: nov,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Status: FINALIZED'), findsOneWidget);
    expect(find.text('ELECTRICITY'), findsOneWidget);
    expect(find.text('Owner B'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Member A'), 200);
    expect(find.text('Member A'), findsOneWidget);
    expect(find.text('Closing Outstanding: Owes ₹400.00'), findsOneWidget);
    expect(find.text('Closing Outstanding: Receives ₹400.00'), findsOneWidget);
    expect(find.text('Finalize'), findsNothing);
  });

  testWidgets('MonthlyStatementDetailScreen shows Export/Share PDF only for FINALIZED and invokes share service', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo('u-member');
    final membersRepo = _FakeMembersRepo();
    final stmtRepo = _FakeStatementsUiRepo();
    addTearDown(authRepo.dispose);

    final nov = BillingMonth.of(2026, 11);
    final draft = (await stmtRepo.generateStatement(
      flatId: 'flat-1',
      billingMonth: nov,
    ))
        .valueOrNull!;

    final fakeShare = _FakeShareService();
    final fakeDeliveries = _FakeDeliveriesRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
          statementDeliveriesRepositoryProvider.overrideWithValue(fakeDeliveries),
          statementShareServiceProvider.overrideWithValue(fakeShare),
        ],
        child: MaterialApp(
          home: MonthlyStatementDetailScreen(
            flatId: 'flat-1',
            billingMonth: nov,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // DRAFT statement must NOT show Export PDF, Share PDF, or Email Statement
    expect(find.text('Export PDF'), findsNothing);
    expect(find.text('Share PDF'), findsNothing);
    expect(find.text('Email Statement'), findsNothing);

    await stmtRepo.finalizeStatement(statementId: draft.id);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
          statementDeliveriesRepositoryProvider.overrideWithValue(fakeDeliveries),
          statementShareServiceProvider.overrideWithValue(fakeShare),
        ],
        child: MaterialApp(
          home: MonthlyStatementDetailScreen(
            flatId: 'flat-1',
            billingMonth: nov,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.text('Share PDF'), findsOneWidget);
    expect(find.text('Email Statement'), findsOneWidget);

    await tester.tap(find.text('Export PDF'));
    await tester.pumpAndSettle();

    expect(fakeShare.sharedCount, 1);
    expect(fakeShare.lastBytes, isNotEmpty);

    // Cancel in Email Statement modal must NOT invoke sendEmail()
    await tester.tap(find.text('Email Statement'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Your finalized monthly statement will be sent to your verified account email.',
      ),
      findsOneWidget,
    );
    expect(find.text('u-member@flatmaates.test'), findsOneWidget);
    expect(find.text('stmt-2026-11'), findsOneWidget);
    expect(find.text('PDF attachment'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(fakeDeliveries.sendEmailCalls, 0);

    // Re-open, confirm, verify loading state + duplicate-tap prevention + success state
    final gate = Completer<void>();
    fakeDeliveries.sendGate = gate;

    await tester.tap(find.text('Email Statement'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Email Statement'));
    await tester.pump();

    expect(find.text('Preparing statement...'), findsOneWidget);
    expect(find.text('Generating PDF...'), findsOneWidget);
    expect(find.text('Sending email...'), findsOneWidget);
    expect(find.text('Sending...'), findsWidgets);

    gate.complete();
    await tester.pumpAndSettle();

    expect(fakeDeliveries.sendEmailCalls, 1);
    expect(find.text('Statement Email Accepted'), findsOneWidget);
    expect(
      find.text('Your statement has been accepted for delivery.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Delivery History'), 200);
    expect(find.text('Delivery History'), findsOneWidget);
    expect(find.text('SHARED'), findsOneWidget);
    expect(find.text('SENT'), findsOneWidget);
  });

  testWidgets('Email Statement failure state supports Try Again and Delivery History renders PREPARED/FAILED/SENT', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo('u-member');
    final membersRepo = _FakeMembersRepo();
    final stmtRepo = _FakeStatementsUiRepo();
    addTearDown(authRepo.dispose);

    final nov = BillingMonth.of(2026, 11);
    final draft = (await stmtRepo.generateStatement(
      flatId: 'flat-1',
      billingMonth: nov,
    ))
        .valueOrNull!;
    await stmtRepo.finalizeStatement(statementId: draft.id);

    final fakeDeliveries = _FakeDeliveriesRepo()
      ..failNextEmail = true
      ..seedHistory([
        StatementDelivery(
          id: 'del-prep',
          statementId: draft.id,
          flatId: 'flat-1',
          memberId: 'm-member',
          channel: StatementDeliveryChannel.email,
          status: StatementDeliveryStatus.prepared,
          recipient: 'u-member@flatmaates.test',
          attemptedAt: DateTime.utc(2026, 11, 30, 10, 0),
          createdAt: DateTime.utc(2026, 11, 30, 10, 0),
          updatedAt: DateTime.utc(2026, 11, 30, 10, 0),
        ),
        StatementDelivery(
          id: 'del-fail',
          statementId: draft.id,
          flatId: 'flat-1',
          memberId: 'm-member',
          channel: StatementDeliveryChannel.email,
          status: StatementDeliveryStatus.failed,
          recipient: 'u-member@flatmaates.test',
          failureCode: 'RATE_LIMITED',
          failureMessage: 'Rate limited. Please wait.',
          attemptedAt: DateTime.utc(2026, 11, 30, 10, 5),
          createdAt: DateTime.utc(2026, 11, 30, 10, 5),
          updatedAt: DateTime.utc(2026, 11, 30, 10, 5),
        ),
      ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
          statementDeliveriesRepositoryProvider.overrideWithValue(fakeDeliveries),
        ],
        child: MaterialApp(
          home: MonthlyStatementDetailScreen(
            flatId: 'flat-1',
            billingMonth: nov,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open Email Statement -> fails -> shows failure state (no fake SENT)
    await tester.tap(find.text('Email Statement'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Email Statement'));
    await tester.pumpAndSettle();

    expect(find.text('Email Not Accepted'), findsOneWidget);
    expect(find.text('Rate limited. Please wait.'), findsWidgets);
    expect(
      find.text('The statement was not successfully accepted for delivery.'),
      findsOneWidget,
    );
    expect(find.text('Try Again'), findsOneWidget);

    // Retry succeeds via backend/repo
    fakeDeliveries.failNextEmail = false;
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('Statement Email Accepted'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Delivery History'), 200);
    expect(find.text('PREPARED'), findsOneWidget);
    expect(find.text('FAILED'), findsOneWidget);
    expect(find.text('SENT'), findsOneWidget);
    expect(
      find.text('You can retry sending a new attempt.'),
      findsOneWidget,
    );
  });

  testWidgets('MonthlyStatementsScreen shows Monthly Closing states, retry, and hides actions for MEMBER', (
    tester,
  ) async {
    final ownerAuth = _FakeAuthRepo('u-owner');
    final memberAuth = _FakeAuthRepo('u-member');
    final membersRepo = _FakeMembersRepo();
    final stmtRepo = _FakeStatementsUiRepo()..failNextClose = true;
    addTearDown(ownerAuth.dispose);
    addTearDown(memberAuth.dispose);

    final nov = BillingMonth.of(2026, 11);
    final dec = BillingMonth.of(2026, 12);
    final decNow = DateTime.utc(2026, 12, 5);

    // 1) Open month (Dec 2026 while now is Dec 5) -> Open, no Close Month
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(ownerAuth),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
        ],
        child: MaterialApp(
          home: MonthlyStatementsScreen(
            flatId: 'flat-1',
            initialMonth: dec,
            nowUtc: decNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monthly Closing'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Close Month'), findsNothing);

    // 2) Eligible month (Nov 2026) -> Ready to Close -> Close Month -> Fails -> Retry Closing -> Finalized
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authRepositoryProvider.overrideWithValue(ownerAuth),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
        ],
        child: MaterialApp(
          home: MonthlyStatementsScreen(
            flatId: 'flat-1',
            initialMonth: nov,
            nowUtc: decNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ready to Close'), findsOneWidget);
    expect(find.text('Close Month'), findsOneWidget);

    await tester.tap(find.text('Close Month'));
    await tester.pumpAndSettle();

    expect(find.text('Closing Failed'), findsOneWidget);
    expect(find.text('Reason: Reconciliation check failed'), findsOneWidget);
    expect(find.text('Retry Closing'), findsOneWidget);

    stmtRepo.failNextClose = false;
    await tester.tap(find.text('Retry Closing'));
    await tester.pumpAndSettle();

    expect(find.text('Finalized'), findsOneWidget);
    expect(find.text('Close Month'), findsNothing);
    expect(find.text('Retry Closing'), findsNothing);

    // 3) Ordinary MEMBER cannot see Close Month or Retry Closing on eligible month
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authRepositoryProvider.overrideWithValue(memberAuth),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          monthlyStatementsRepositoryProvider.overrideWithValue(stmtRepo),
        ],
        child: MaterialApp(
          home: MonthlyStatementsScreen(
            flatId: 'flat-1',
            initialMonth: BillingMonth.of(2026, 10),
            nowUtc: decNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ready to Close'), findsOneWidget);
    expect(find.text('Close Month'), findsNothing);
    expect(find.text('Retry Closing'), findsNothing);
  });
}

class _FakeDeliveriesRepo implements StatementDeliveriesRepository {
  final List<StatementDelivery> _items = [];
  int sendEmailCalls = 0;
  bool failNextEmail = false;
  Completer<void>? sendGate;

  void seedHistory(List<StatementDelivery> seeded) {
    _items.addAll(seeded);
  }

  @override
  Future<Result<List<StatementDelivery>>> getHistory(String statementId) async =>
      Success<List<StatementDelivery>>(
        _items.where((d) => d.statementId == statementId).toList(),
      );

  @override
  Future<Result<String>> createAttempt({
    required String statementId,
    required StatementDeliveryChannel channel,
    String? recipient,
    String? subject,
  }) async {
    final now = DateTime.utc(2026, 11, 30, 12, 0);
    final id = 'del-${_items.length + 1}';
    _items.add(
      StatementDelivery(
        id: id,
        statementId: statementId,
        flatId: 'flat-1',
        memberId: 'm-member',
        channel: channel,
        status: StatementDeliveryStatus.prepared,
        recipient: recipient,
        subject: subject,
        attemptedAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    return Success<String>(id);
  }

  @override
  Future<Result<StatementDelivery>> markShared(String deliveryId) async {
    final idx = _items.indexWhere((d) => d.id == deliveryId);
    final old = _items[idx];
    final updated = StatementDelivery(
      id: old.id,
      statementId: old.statementId,
      flatId: old.flatId,
      memberId: old.memberId,
      channel: old.channel,
      status: StatementDeliveryStatus.shared,
      recipient: old.recipient,
      subject: old.subject,
      attemptedAt: old.attemptedAt,
      deliveredAt: DateTime.utc(2026, 11, 30, 12, 1),
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 30, 12, 1),
    );
    _items[idx] = updated;
    return Success<StatementDelivery>(updated);
  }

  @override
  Future<Result<StatementDelivery>> markSent({
    required String deliveryId,
    String? externalReference,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<StatementDelivery>> markFailed({
    required String deliveryId,
    String? failureCode,
    required String failureMessage,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<StatementDelivery>> sendEmail({
    required String statementId,
    required String recipientEmail,
    String? idempotencyKey,
  }) async {
    sendEmailCalls++;
    if (sendGate != null) {
      await sendGate!.future;
      sendGate = null;
    }
    if (failNextEmail) {
      return const Failure<StatementDelivery>(
        ValidationError(
          userMessage: 'Rate limited. Please wait.',
          developerMessage: 'Simulated failure',
        ),
      );
    }
    final now = DateTime.utc(2026, 11, 30, 12, 5);
    final sent = StatementDelivery(
      id: 'del-email-${_items.length + 1}',
      statementId: statementId,
      flatId: 'flat-1',
      memberId: 'm-member',
      channel: StatementDeliveryChannel.email,
      status: StatementDeliveryStatus.sent,
      recipient: recipientEmail,
      subject: 'FlatMaates - November 2026 Monthly Financial Statement',
      externalReference: 're_test_1',
      attemptedAt: now,
      deliveredAt: now,
      createdAt: now,
      updatedAt: now,
    );
    _items.insert(0, sent);
    return Success<StatementDelivery>(sent);
  }
}

class _FakeShareService extends StatementShareService {
  int sharedCount = 0;
  Uint8List? lastBytes;

  @override
  Future<Result<void>> sharePdf({
    required Uint8List pdfBytes,
    required String fileName,
    required String subject,
    required String text,
  }) async {
    sharedCount++;
    lastBytes = pdfBytes;
    return const Success<void>(null);
  }
}
