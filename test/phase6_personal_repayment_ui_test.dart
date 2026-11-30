import 'dart:async';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/auth/domain/auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/domain/flat_repository.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/members/domain/members_repository.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_repayments_repository.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_transactions_repository.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_balance.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_outstanding.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_repayment.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_transaction.dart';
import 'package:flatmaates/features/personal_ledger/presentation/create_personal_repayment_screen.dart';
import 'package:flatmaates/features/personal_ledger/presentation/personal_ledger_screen.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_repayments_providers.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_transactions_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this.userId);
  final String userId;
  final _ctrl = StreamController<AuthUser?>.broadcast();

  AuthUser get _user => AuthUser(
        id: userId,
        email: '$userId@flatmaates.test',
        fullName: userId == 'u-devant' ? 'Devant' : 'Rahul',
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

class _FakeFlatsRepo implements FlatRepository {
  @override
  Future<Result<Flat>> getFlatById(String flatId) async => Success<Flat>(
        Flat(
          id: flatId,
          name: 'Skyline 402',
          status: FlatStatus.active,
          createdBy: 'u-rahul',
          createdAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 1, 1),
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMembersRepo implements MembersRepository {
  @override
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId) async =>
      Success<List<FlatMember>>([
        FlatMember(
          id: 'm-rahul',
          flatId: flatId,
          userId: 'u-rahul',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 1, 1),
          fullName: 'Rahul',
        ),
        FlatMember(
          id: 'm-devant',
          flatId: flatId,
          userId: 'u-devant',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 1, 1),
          fullName: 'Devant',
        ),
      ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePersonalTxRepo implements PersonalTransactionsRepository {
  @override
  Future<Result<List<PersonalTransaction>>> getTransactions(
    String flatId,
  ) async =>
      const Success<List<PersonalTransaction>>(<PersonalTransaction>[]);

  @override
  Future<Result<List<PersonalBalance>>> getPersonalBalances(
    String flatId,
  ) async =>
      const Success<List<PersonalBalance>>([
        PersonalBalance(
          flatId: 'flat-1',
          memberId: 'm-devant',
          moneyGivenPaise: 0,
          moneyReceivedPaise: 60000,
          balancePaise: 60000,
        ),
        PersonalBalance(
          flatId: 'flat-1',
          memberId: 'm-rahul',
          moneyGivenPaise: 60000,
          moneyReceivedPaise: 0,
          balancePaise: -60000,
        ),
      ]);

  @override
  Future<Result<PersonalTransaction>> createTransaction({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<PersonalTransaction>> cancelTransaction(
    String transactionId,
  ) =>
      throw UnimplementedError();
}

class _FakePersonalRepaymentsRepo implements PersonalRepaymentsRepository {
  final List<PersonalRepayment> items = [];
  int outstandingPaise = 60000; // Rahul owes Devant ₹600
  bool failOutstanding = false;
  bool failRepayments = false;
  AppFailure? nextCreateFailure;
  Completer<Result<PersonalRepayment>>? pendingCreateCompleter;
  int createCalls = 0;

  @override
  Future<Result<List<PersonalRepayment>>> getPersonalRepayments(
    String flatId,
  ) async {
    if (failRepayments) {
      return const Failure<List<PersonalRepayment>>(
        NetworkError(
          userMessage: 'Unable to load repayments.',
          developerMessage: 'sim err',
        ),
      );
    }
    return Success<List<PersonalRepayment>>(
      items.where((r) => r.flatId == flatId).toList(growable: false),
    );
  }

  @override
  Future<Result<List<PersonalOutstanding>>> getPersonalOutstandingBalances(
    String flatId,
  ) async {
    if (failOutstanding) {
      return const Failure<List<PersonalOutstanding>>(
        NetworkError(
          userMessage: 'Unable to load outstanding obligations.',
          developerMessage: 'sim err',
        ),
      );
    }
    if (outstandingPaise <= 0) {
      return const Success<List<PersonalOutstanding>>(<PersonalOutstanding>[]);
    }
    return Success<List<PersonalOutstanding>>([
      PersonalOutstanding(
        flatId: flatId,
        debtorMemberId: 'm-rahul',
        creditorMemberId: 'm-devant',
        outstandingPaise: outstandingPaise,
      ),
    ]);
  }

  @override
  Future<Result<PersonalRepayment>> createPersonalRepayment({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  }) async {
    createCalls++;
    if (pendingCreateCompleter != null) {
      return pendingCreateCompleter!.future;
    }
    if (nextCreateFailure != null) {
      final f = nextCreateFailure!;
      nextCreateFailure = null;
      return Failure<PersonalRepayment>(f);
    }
    outstandingPaise -= amountPaise;
    final now = DateTime.utc(2026, 11, 30, 12);
    final rep = PersonalRepayment(
      id: 'rep-${items.length + 1}',
      flatId: flatId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      status: PersonalRepaymentStatus.recorded,
      occurredAt: occurredAt ?? now,
      createdBy: 'u-devant',
      createdAt: now,
      updatedAt: now,
    );
    items.insert(0, rep);
    return Success<PersonalRepayment>(rep);
  }

  @override
  Future<Result<PersonalRepayment>> cancelPersonalRepayment(
    String repaymentId,
  ) async {
    final idx = items.indexWhere((r) => r.id == repaymentId);
    final existing = items[idx];
    outstandingPaise += existing.amountPaise;
    final cancelled = PersonalRepayment(
      id: existing.id,
      flatId: existing.flatId,
      fromMemberId: existing.fromMemberId,
      toMemberId: existing.toMemberId,
      amountPaise: existing.amountPaise,
      description: existing.description,
      status: PersonalRepaymentStatus.cancelled,
      occurredAt: existing.occurredAt,
      createdBy: existing.createdBy,
      createdAt: existing.createdAt,
      updatedAt: DateTime.utc(2026, 11, 30, 13),
    );
    items[idx] = cancelled;
    return Success<PersonalRepayment>(cancelled);
  }
}

Widget _buildRouterApp({
  required _FakeAuthRepo authRepo,
  required _FakePersonalRepaymentsRepo repRepo,
}) {
  final router = GoRouter(
    initialLocation: '/flats/flat-1/personal-ledger',
    routes: [
      GoRoute(
        path: '/flats/:flatId/personal-ledger',
        builder: (context, state) => PersonalLedgerScreen(
          flatId: state.pathParameters['flatId']!,
        ),
      ),
      GoRoute(
        path: '/flats/:flatId/personal-ledger/repay',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return CreatePersonalRepaymentScreen(
            flatId: state.pathParameters['flatId']!,
            debtorMemberId: extra['debtorMemberId'] as String,
            creditorMemberId: extra['creditorMemberId'] as String,
            outstandingPaise: extra['outstandingPaise'] as int,
          );
        },
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(authRepo),
      flatRepositoryProvider.overrideWithValue(_FakeFlatsRepo()),
      membersRepositoryProvider.overrideWithValue(_FakeMembersRepo()),
      personalTransactionsRepositoryProvider
          .overrideWithValue(_FakePersonalTxRepo()),
      personalRepaymentsRepositoryProvider.overrideWithValue(repRepo),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets(
      'PersonalLedgerScreen shows perspective, records repayment with confirmation, and cancels repayment',
      (tester) async {
    final authRepo = _FakeAuthRepo('u-devant');
    final repRepo = _FakePersonalRepaymentsRepo();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(_buildRouterApp(authRepo: authRepo, repRepo: repRepo));
    await tester.pumpAndSettle();

    // Perspective for Devant: Rahul owes you ₹600.00
    await tester.scrollUntilVisible(find.text('Outstanding Obligations'), 300);
    expect(find.text('Outstanding Obligations'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Rahul\nowes you ₹600.00'), 300);
    expect(find.text('Rahul\nowes you ₹600.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('No repayments yet.'), 300);
    expect(find.text('No repayments yet.'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Record Repayment'), -300);
    // Navigate to CreatePersonalRepaymentScreen
    await tester.tap(find.text('Record Repayment'));
    await tester.pumpAndSettle();

    expect(find.text('Outstanding: ₹600.00'), findsOneWidget);

    // Zero rejected
    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Record Repayment'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Record Repayment'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextFormField).first);
    expect(
      find.text('Enter a valid amount (max 2 decimal places).'),
      findsOneWidget,
    );

    // Over outstanding rejected
    await tester.enterText(find.byType(TextFormField).first, '601');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Record Repayment'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Record Repayment'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextFormField).first);
    expect(find.text('Cannot exceed ₹600.00.'), findsOneWidget);

    // Valid ₹400 + description -> Confirmation dialog
    await tester.enterText(find.byType(TextFormField).first, '400');
    await tester.ensureVisible(find.byType(TextFormField).last);
    await tester.enterText(
      find.byType(TextFormField).last,
      'Dinner repayment',
    );
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Record Repayment'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Record Repayment'));
    await tester.pumpAndSettle();

    expect(find.text('Record repayment?'), findsOneWidget);
    expect(find.text('Rahul pays Devant'), findsOneWidget);
    expect(find.text('Amount: ₹400.00'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Outstanding: ₹600.00'),
      ),
      findsOneWidget,
    );
    expect(find.text('Remaining: ₹200.00'), findsOneWidget);

    // Confirm submission
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Record Repayment'),
      ),
    );
    await tester.pumpAndSettle();

    // Returned to PersonalLedgerScreen with updated outstanding & history
    expect(
      find.text('Repayment of ₹400.00 recorded successfully.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Rahul\nowes you ₹200.00'), 300);
    expect(find.text('Rahul\nowes you ₹200.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Rahul → You'), 300);
    expect(find.text('Rahul → You'), findsOneWidget);
    expect(find.text('₹400.00 received'), findsOneWidget);
    expect(find.text('Dinner repayment'), findsOneWidget);
    expect(find.text('RECORDED'), findsOneWidget);

    // Cancel repayment via menu (scroll past FAB so button is unobstructed)
    await tester.drag(find.byType(ListView), const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Repayment actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel Repayment'));
    await tester.pumpAndSettle();

    expect(find.text('Cancel this repayment?'), findsOneWidget);
    expect(
      find.textContaining('restore ₹400.00 to the outstanding balance'),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Cancel Repayment'),
      ),
    );
    await tester.pumpAndSettle();

    // Outstanding restored to ₹600.00, cancelled record remains visible, and cancel action is gone
    await tester.scrollUntilVisible(find.text('Rahul\nowes you ₹600.00'), -300);
    expect(find.text('Rahul\nowes you ₹600.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('CANCELLED'), 300);
    expect(find.text('CANCELLED'), findsOneWidget);
    expect(find.byTooltip('Repayment actions'), findsNothing);
  });

  testWidgets('Rahul perspective shows You owe Devant ₹600.00 and You → Devant paid',
      (tester) async {
    final authRepo = _FakeAuthRepo('u-rahul');
    final repRepo = _FakePersonalRepaymentsRepo();
    repRepo.items.add(
      PersonalRepayment(
        id: 'rep-hist-1',
        flatId: 'flat-1',
        fromMemberId: 'm-rahul',
        toMemberId: 'm-devant',
        amountPaise: 40000,
        status: PersonalRepaymentStatus.recorded,
        occurredAt: DateTime.utc(2026, 11, 30, 12),
        createdBy: 'u-devant',
        createdAt: DateTime.utc(2026, 11, 30, 12),
        updatedAt: DateTime.utc(2026, 11, 30, 12),
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(_buildRouterApp(authRepo: authRepo, repRepo: repRepo));
    await tester.pumpAndSettle();

    expect(find.text('You owe Devant ₹600.00'), findsWidgets);
    await tester.scrollUntilVisible(find.text('You → Devant'), 300);
    expect(find.text('You → Devant'), findsOneWidget);
    expect(find.text('₹400.00 paid'), findsOneWidget);
    // Rahul (non-creator MEMBER) cannot cancel Devant's recorded repayment
    expect(find.byTooltip('Repayment actions'), findsNothing);
  });

  testWidgets(
      'CreatePersonalRepaymentScreen prevents duplicate submission and shows backend error',
      (tester) async {
    final authRepo = _FakeAuthRepo('u-devant');
    final repRepo = _FakePersonalRepaymentsRepo();
    repRepo.pendingCreateCompleter = Completer<Result<PersonalRepayment>>();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(_FakeMembersRepo()),
          personalRepaymentsRepositoryProvider.overrideWithValue(repRepo),
        ],
        child: const MaterialApp(
          home: CreatePersonalRepaymentScreen(
            flatId: 'flat-1',
            debtorMemberId: 'm-rahul',
            creditorMemberId: 'm-devant',
            outstandingPaise: 60000,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '400');
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Record Repayment'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Record Repayment'),
      ),
    );
    await tester.pump();

    // Submit button is disabled while in-flight
    final btn = tester.widget<FilledButton>(
      find.descendant(
        of: find.byType(Form),
        matching: find.byType(FilledButton),
      ),
    );
    expect(btn.onPressed, isNull);
    expect(repRepo.createCalls, 1);

    // Complete with over-repayment error
    repRepo.pendingCreateCompleter!.complete(
      const Failure<PersonalRepayment>(
        BusinessRuleError(
          userMessage:
              'Repayment exceeds the current outstanding amount. Refresh the balance and try again.',
          developerMessage: 'exceeds outstanding balance',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This repayment exceeds the current outstanding amount. The balance may have changed. Please refresh and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Empty and error states render properly', (tester) async {
    final authRepo = _FakeAuthRepo('u-devant');
    final repRepo = _FakePersonalRepaymentsRepo()
      ..outstandingPaise = 0
      ..failRepayments = true;
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(_buildRouterApp(authRepo: authRepo, repRepo: repRepo));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text("You're all settled up."),
      300,
    );
    expect(find.text("You're all settled up."), findsOneWidget);
    expect(find.text('No outstanding personal repayments.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Unable to load repayments.'),
      300,
    );
    expect(find.text('Unable to load repayments.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    // Retry recovers to empty repayments (scroll past FAB)
    repRepo.failRepayments = false;
    await tester.drag(find.byType(ListView), const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('No repayments yet.'), 300);
    expect(find.text('No repayments yet.'), findsOneWidget);
  });
}
