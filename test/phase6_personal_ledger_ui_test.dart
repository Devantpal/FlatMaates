import 'dart:async';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/auth/domain/auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/domain/flat_repository.dart';
import 'package:flatmaates/features/flat/presentation/flat_detail_screen.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/members/domain/members_repository.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_transactions_repository.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_balance.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_transaction.dart';
import 'package:flatmaates/features/personal_ledger/presentation/create_personal_transaction_screen.dart';
import 'package:flatmaates/features/personal_ledger/presentation/personal_ledger_screen.dart';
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
        fullName: 'Devant',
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
  Future<Result<Flat>> createFlat({
    required String name,
    String? description,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<List<Flat>>> getMyFlats() => throw UnimplementedError();

  @override
  Future<Result<CreatedInviteResult>> createInvite({
    required String flatId,
    int expiresInHours = 72,
    int maxUses = 10,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<List<FlatInvite>>> getFlatInvites(String flatId) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> revokeInvite(String inviteId) =>
      throw UnimplementedError();

  @override
  Future<Result<JoinFlatResult>> joinFlatWithInvite(String rawCode) =>
      throw UnimplementedError();
}

class _FakeMembersRepo implements MembersRepository {
  @override
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId) async =>
      Success<List<FlatMember>>([
        FlatMember(
          id: 'm-devant',
          flatId: flatId,
          userId: 'u-devant',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 1, 1),
          fullName: 'Devant',
        ),
        FlatMember(
          id: 'm-rahul',
          flatId: flatId,
          userId: 'u-rahul',
          role: FlatRole.owner,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 1, 1),
          fullName: 'Rahul',
        ),
      ]);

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

class _FakePersonalRepo implements PersonalTransactionsRepository {
  final List<PersonalTransaction> items = [];
  List<PersonalBalance>? overrideBalances;
  bool failBalances = false;
  int createCalls = 0;
  int cancelCalls = 0;

  @override
  Future<Result<List<PersonalTransaction>>> getTransactions(
    String flatId,
  ) async =>
      Success<List<PersonalTransaction>>(
        items.where((t) => t.flatId == flatId).toList(growable: false),
      );

  @override
  Future<Result<List<PersonalBalance>>> getPersonalBalances(
    String flatId,
  ) async {
    if (failBalances) {
      return const Failure<List<PersonalBalance>>(
        NetworkError(
          userMessage: 'Unable to load personal balances.',
          developerMessage: 'Simulated error',
        ),
      );
    }
    if (overrideBalances != null) {
      return Success<List<PersonalBalance>>(overrideBalances!);
    }

    final given = <String, int>{'m-devant': 0, 'm-rahul': 0};
    final received = <String, int>{'m-devant': 0, 'm-rahul': 0};
    for (final tx in items.where((t) => t.flatId == flatId)) {
      if (tx.status.isRecorded) {
        given[tx.fromMemberId] = (given[tx.fromMemberId] ?? 0) + tx.amountPaise;
        received[tx.toMemberId] =
            (received[tx.toMemberId] ?? 0) + tx.amountPaise;
      }
    }
    return Success<List<PersonalBalance>>([
      PersonalBalance(
        flatId: flatId,
        memberId: 'm-devant',
        moneyGivenPaise: given['m-devant']!,
        moneyReceivedPaise: received['m-devant']!,
        balancePaise: received['m-devant']! - given['m-devant']!,
      ),
      PersonalBalance(
        flatId: flatId,
        memberId: 'm-rahul',
        moneyGivenPaise: given['m-rahul']!,
        moneyReceivedPaise: received['m-rahul']!,
        balancePaise: received['m-rahul']! - given['m-rahul']!,
      ),
    ]);
  }

  @override
  Future<Result<PersonalTransaction>> createTransaction({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  }) async {
    createCalls++;
    final now = DateTime.utc(2026, 11, 30, 12, 0);
    final tx = PersonalTransaction(
      id: 'pt-${items.length + 1}',
      flatId: flatId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      status: PersonalTransactionStatus.recorded,
      occurredAt: occurredAt ?? now,
      createdBy: 'u-devant',
      createdAt: now,
      updatedAt: now,
    );
    items.insert(0, tx);
    return Success<PersonalTransaction>(tx);
  }

  @override
  Future<Result<PersonalTransaction>> cancelTransaction(
    String transactionId,
  ) async {
    cancelCalls++;
    final idx = items.indexWhere((t) => t.id == transactionId);
    final old = items[idx];
    final updated = PersonalTransaction(
      id: old.id,
      flatId: old.flatId,
      fromMemberId: old.fromMemberId,
      toMemberId: old.toMemberId,
      amountPaise: old.amountPaise,
      description: old.description,
      status: PersonalTransactionStatus.cancelled,
      occurredAt: old.occurredAt,
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 30, 12, 5),
    );
    items[idx] = updated;
    return Success<PersonalTransaction>(updated);
  }
}

void main() {
  testWidgets('FlatDetailScreen navigates to PersonalLedgerScreen, creates, and cancels transaction', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo('u-devant');
    final flatsRepo = _FakeFlatsRepo();
    final membersRepo = _FakeMembersRepo();
    final personalRepo = _FakePersonalRepo();
    addTearDown(authRepo.dispose);

    final router = GoRouter(
      initialLocation: '/flats/flat-1',
      routes: [
        GoRoute(
          path: '/flats/:flatId',
          builder: (_, state) =>
              FlatDetailScreen(flatId: state.pathParameters['flatId']!),
        ),
        GoRoute(
          path: '/flats/:flatId/personal-ledger',
          builder: (_, state) =>
              PersonalLedgerScreen(flatId: state.pathParameters['flatId']!),
        ),
        GoRoute(
          path: '/flats/:flatId/personal-ledger/new',
          builder: (_, state) => CreatePersonalTransactionScreen(
            flatId: state.pathParameters['flatId']!,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          flatRepositoryProvider.overrideWithValue(flatsRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          personalTransactionsRepositoryProvider
              .overrideWithValue(personalRepo),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Personal Ledger'), 300);
    await tester.ensureVisible(find.text('Personal Ledger'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personal Ledger'));
    await tester.pumpAndSettle();

    // Empty + Settled state
    expect(find.text('Settled'), findsWidgets);
    expect(find.text('No personal transactions yet.'), findsOneWidget);

    // Navigate to CreatePersonalTransactionScreen
    await tester.tap(find.widgetWithText(FilledButton, 'Record Transaction'));
    await tester.pumpAndSettle();

    // Invalid amount 0 blocked
    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.tap(find.text('Continue to Confirm'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid amount greater than zero.'),
      findsOneWidget,
    );
    expect(personalRepo.createCalls, 0);

    // Valid ₹1000 -> confirmation dialog -> RPC
    await tester.enterText(find.byType(TextFormField).first, '1000');
    await tester.enterText(find.byType(TextFormField).last, 'Personal loan');
    await tester.tap(find.text('Continue to Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Personal Transaction'), findsOneWidget);
    expect(find.text('From: Devant'), findsOneWidget);
    expect(find.text('To: Rahul'), findsOneWidget);
    await tester.tap(find.text('Record Transaction'));
    await tester.pumpAndSettle();

    expect(personalRepo.createCalls, 1);
    expect(personalRepo.items.single.amountPaise, 100000);
    expect(find.text('You owe ₹1000.00'), findsOneWidget);
    expect(find.text('You gave Rahul'), findsOneWidget);

    // Cancel transaction via confirmation dialog
    await tester.tap(find.byTooltip('Cancel Transaction'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this personal transaction?'), findsOneWidget);
    await tester.tap(find.text('Cancel Transaction'));
    await tester.pumpAndSettle();

    expect(personalRepo.cancelCalls, 1);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Settled'), findsWidgets);
  });

  testWidgets('PersonalLedgerScreen translates roommate perspective and handles error + retry', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo('u-devant');
    final flatsRepo = _FakeFlatsRepo();
    final membersRepo = _FakeMembersRepo();
    final personalRepo = _FakePersonalRepo()
      ..failBalances = true
      ..overrideBalances = const [
        PersonalBalance(
          flatId: 'flat-1',
          memberId: 'm-devant',
          moneyGivenPaise: 40000,
          moneyReceivedPaise: 100000,
          balancePaise: 60000,
        ),
        PersonalBalance(
          flatId: 'flat-1',
          memberId: 'm-rahul',
          moneyGivenPaise: 100000,
          moneyReceivedPaise: 40000,
          balancePaise: -60000,
        ),
      ];
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          flatRepositoryProvider.overrideWithValue(flatsRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          personalTransactionsRepositoryProvider
              .overrideWithValue(personalRepo),
        ],
        child: const MaterialApp(home: PersonalLedgerScreen(flatId: 'flat-1')),
      ),
    );
    await tester.pumpAndSettle();

    // Error state + Retry
    expect(find.text('Unable to load personal balances.'), findsOneWidget);
    personalRepo.failBalances = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    // Positive balance for Devant (+₹600) and negative for Rahul (-₹600)
    expect(find.text('You are owed ₹600.00'), findsOneWidget);
    expect(find.text('Rahul owes you ₹600.00'), findsOneWidget);

    // Flip: Rahul balance = +₹600 -> You owe Rahul ₹600.00
    personalRepo.overrideBalances = const [
      PersonalBalance(
        flatId: 'flat-1',
        memberId: 'm-devant',
        moneyGivenPaise: 100000,
        moneyReceivedPaise: 40000,
        balancePaise: -60000,
      ),
      PersonalBalance(
        flatId: 'flat-1',
        memberId: 'm-rahul',
        moneyGivenPaise: 40000,
        moneyReceivedPaise: 100000,
        balancePaise: 60000,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          flatRepositoryProvider.overrideWithValue(flatsRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          personalTransactionsRepositoryProvider
              .overrideWithValue(personalRepo),
        ],
        child: const MaterialApp(home: PersonalLedgerScreen(flatId: 'flat-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You owe ₹600.00'), findsOneWidget);
    expect(find.text('You owe Rahul ₹600.00'), findsOneWidget);
  });
}
