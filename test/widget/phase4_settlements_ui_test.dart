import 'dart:async';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/auth/domain/auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/members/domain/members_repository.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flatmaates/features/payments/domain/payment_event_models.dart';
import 'package:flatmaates/features/settlements/data/member_outstanding_balances_repository.dart';
import 'package:flatmaates/features/settlements/data/settlements_repository.dart';
import 'package:flatmaates/features/settlements/domain/member_outstanding_balance_models.dart';
import 'package:flatmaates/features/settlements/domain/settlement_models.dart';
import 'package:flatmaates/features/settlements/presentation/create_settlement_screen.dart';
import 'package:flatmaates/features/settlements/presentation/flat_balances_screen.dart';
import 'package:flatmaates/features/settlements/presentation/member_outstanding_balances_providers.dart';
import 'package:flatmaates/features/settlements/presentation/settlement_history_screen.dart';
import 'package:flatmaates/features/settlements/presentation/settlements_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeAuthRepo implements AuthRepository {
  final _ctrl = StreamController<AuthUser?>.broadcast();
  final AuthUser _user = const AuthUser(
    id: 'u-a',
    email: 'a@flatmaates.test',
    fullName: 'Member A',
  );

  @override
  Stream<AuthUser?> authStateChanges() => _ctrl.stream;

  @override
  AuthUser? getCurrentUser() => _user;

  @override
  Future<Result<AuthUser>> signIn({required String email, required String password}) async =>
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
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId) async =>
      Success<List<FlatMember>>([
        FlatMember(
          id: 'm-a',
          flatId: flatId,
          userId: 'u-a',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 11, 1),
          fullName: 'Member A',
        ),
        FlatMember(
          id: 'm-b',
          flatId: flatId,
          userId: 'u-b',
          role: FlatRole.owner,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 11, 1),
          fullName: 'Owner B',
        ),
        FlatMember(
          id: 'm-c',
          flatId: flatId,
          userId: 'u-c',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 11, 1),
          fullName: 'Member C',
        ),
      ]);

  @override
  Future<Result<FlatMember>> changeMemberRole({required String memberId, required FlatRole newRole}) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> leaveFlat(String flatId) => throw UnimplementedError();

  @override
  Future<Result<void>> removeMember(String memberId, {String? reason}) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> transferOwnership({required String flatId, required String targetMemberId}) =>
      throw UnimplementedError();
}

class _FakeReconciledRepo implements MemberOutstandingBalancesRepository, SettlementsRepository {
  final List<Settlement> _settlements = [];
  bool failNext = false;

  @override
  Future<Result<List<MemberOutstandingBalance>>> getOutstandingBalancesForFlat(
    String flatId,
  ) async {
    if (failNext) {
      return const Failure<List<MemberOutstandingBalance>>(
        NetworkError(developerMessage: 'Simulated network error'),
      );
    }
    final completedPaidA = _settlements
        .where((s) => s.status == SettlementStatus.completed && s.fromMemberId == 'm-a')
        .fold<int>(0, (sum, s) => sum + s.amount.paise);
    final completedRecvB = _settlements
        .where((s) => s.status == SettlementStatus.completed && s.toMemberId == 'm-b')
        .fold<int>(0, (sum, s) => sum + s.amount.paise);

    return Success<List<MemberOutstandingBalance>>([
      MemberOutstandingBalance(
        flatId: flatId,
        memberId: 'm-a',
        ledgerCreditPaise: 0,
        ledgerDebitPaise: 100000,
        ledgerBalancePaise: -100000,
        settlementPaidPaise: completedPaidA,
        settlementReceivedPaise: 0,
        outstandingBalancePaise: -100000 + completedPaidA,
      ),
      MemberOutstandingBalance(
        flatId: flatId,
        memberId: 'm-b',
        ledgerCreditPaise: 100000,
        ledgerDebitPaise: 0,
        ledgerBalancePaise: 100000,
        settlementPaidPaise: 0,
        settlementReceivedPaise: completedRecvB,
        outstandingBalancePaise: 100000 - completedRecvB,
      ),
      const MemberOutstandingBalance(
        flatId: 'flat-1',
        memberId: 'm-c',
        ledgerCreditPaise: 0,
        ledgerDebitPaise: 0,
        ledgerBalancePaise: 0,
        settlementPaidPaise: 0,
        settlementReceivedPaise: 0,
        outstandingBalancePaise: 0,
      ),
    ]);
  }

  @override
  Future<Result<MemberOutstandingBalance?>> getOutstandingBalanceForMember({
    required String flatId,
    required String memberId,
  }) async =>
      const Success<MemberOutstandingBalance?>(null);

  @override
  Future<Result<List<Settlement>>> getFlatSettlements(String flatId) async =>
      Success<List<Settlement>>(List<Settlement>.from(_settlements));

  @override
  Future<Result<Settlement>> createSettlement({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
    PaymentMethod paymentMethod = PaymentMethod.upi,
    String? reference,
    String? note,
  }) async {
    if (failNext) {
      return const Failure<Settlement>(
        AuthorizationError(developerMessage: 'Simulated RPC denial'),
      );
    }
    final check = SettlementValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amount: amount,
    );
    if (check.isFailure) return Failure<Settlement>(check.failureOrNull!);

    final now = DateTime.now().toUtc();
    final created = Settlement(
      id: 'st-${_settlements.length + 1}',
      flatId: flatId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amount: amount,
      status: SettlementStatus.pending,
      paymentMethod: paymentMethod,
      reference: reference,
      note: note,
      initiatedAt: now,
      createdBy: 'u-a',
      createdAt: now,
      updatedAt: now,
    );
    _settlements.add(created);
    return Success<Settlement>(created);
  }

  @override
  Future<Result<Settlement>> completeSettlement({
    required String settlementId,
    PaymentMethod? paymentMethod,
    String? reference,
  }) async {
    final idx = _settlements.indexWhere((s) => s.id == settlementId);
    final old = _settlements[idx];
    final updated = Settlement(
      id: old.id,
      flatId: old.flatId,
      fromMemberId: old.fromMemberId,
      toMemberId: old.toMemberId,
      amount: old.amount,
      status: SettlementStatus.completed,
      paymentMethod: paymentMethod ?? old.paymentMethod,
      reference: reference ?? old.reference,
      note: old.note,
      initiatedAt: old.initiatedAt,
      confirmedAt: DateTime.now().toUtc(),
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _settlements[idx] = updated;
    return Success<Settlement>(updated);
  }

  @override
  Future<Result<Settlement>> cancelSettlement(String settlementId) async {
    final idx = _settlements.indexWhere((s) => s.id == settlementId);
    final old = _settlements[idx];
    final updated = Settlement(
      id: old.id,
      flatId: old.flatId,
      fromMemberId: old.fromMemberId,
      toMemberId: old.toMemberId,
      amount: old.amount,
      status: SettlementStatus.cancelled,
      paymentMethod: old.paymentMethod,
      reference: old.reference,
      note: old.note,
      initiatedAt: old.initiatedAt,
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _settlements[idx] = updated;
    return Success<Settlement>(updated);
  }
}

void main() {
  testWidgets('FlatBalancesScreen renders positive, negative, and zero balances', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo();
    final membersRepo = _FakeMembersRepo();
    final repo = _FakeReconciledRepo();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          memberOutstandingBalancesRepositoryProvider.overrideWithValue(repo),
          settlementsRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: FlatBalancesScreen(flatId: 'flat-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Owes ₹1000.00'), findsWidgets);
    expect(find.text('Receives ₹1000.00'), findsOneWidget);
    expect(find.text('Settled'), findsWidgets);
    expect(find.text('Settle Up'), findsOneWidget);
  });

  testWidgets('CreateSettlementScreen validates invalid amount and submits valid settlement', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo();
    final membersRepo = _FakeMembersRepo();
    final repo = _FakeReconciledRepo();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          memberOutstandingBalancesRepositoryProvider.overrideWithValue(repo),
          settlementsRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: CreateSettlementScreen(
            flatId: 'flat-1',
            initialToMemberId: 'm-b',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Invalid amount 0
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount (₹)'), '0');
    await tester.tap(find.text('Submit Settlement'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount greater than zero.'), findsOneWidget);

    // Valid amount 600
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount (₹)'), '600');
    await tester.tap(find.text('Submit Settlement'));
    await tester.pumpAndSettle();

    final list = (await repo.getFlatSettlements('flat-1')).valueOrNull!;
    expect(list, hasLength(1));
    expect(list.single.amount.paise, 60000);
    expect(list.single.status, SettlementStatus.pending);
  });

  test('PENDING does not alter balance; COMPLETED reduces debt; CANCELLED restores', () async {
    final repo = _FakeReconciledRepo();
    final container = ProviderContainer(
      overrides: [
        memberOutstandingBalancesRepositoryProvider.overrideWithValue(repo),
        settlementsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    final ctrl = container.read(settlementsControllerProvider.notifier);

    // Create PENDING 600 -> balance stays -1000 / +1000
    final s1 = await ctrl.createSettlement(
      flatId: 'flat-1',
      fromMemberId: 'm-a',
      toMemberId: 'm-b',
      amount: const Money.fromPaise(60000),
    );
    expect(s1, isNotNull);
    var balances = await container.read(outstandingBalancesForFlatProvider('flat-1').future);
    expect(balances.firstWhere((b) => b.memberId == 'm-a').outstandingBalancePaise, -100000);

    // Complete -> balance updates to -400 / +400
    expect(await ctrl.completeSettlement(flatId: 'flat-1', settlementId: s1!.id), isTrue);
    balances = await container.read(outstandingBalancesForFlatProvider('flat-1').future);
    expect(balances.firstWhere((b) => b.memberId == 'm-a').outstandingBalancePaise, -40000);
    expect(balances.firstWhere((b) => b.memberId == 'm-b').outstandingBalancePaise, 40000);

    // Create & Cancel second settlement -> balance unchanged
    final s2 = await ctrl.createSettlement(
      flatId: 'flat-1',
      fromMemberId: 'm-a',
      toMemberId: 'm-b',
      amount: const Money.fromPaise(20000),
    );
    expect(await ctrl.cancelSettlement(flatId: 'flat-1', settlementId: s2!.id), isTrue);
    balances = await container.read(outstandingBalancesForFlatProvider('flat-1').future);
    expect(balances.firstWhere((b) => b.memberId == 'm-a').outstandingBalancePaise, -40000);

    // Repository error handling
    repo.failNext = true;
    final failed = await ctrl.createSettlement(
      flatId: 'flat-1',
      fromMemberId: 'm-a',
      toMemberId: 'm-b',
      amount: const Money.fromPaise(10000),
    );
    expect(failed, isNull);
    expect(container.read(settlementsControllerProvider).failure, isA<AuthorizationError>());
  });

  testWidgets('SettlementHistoryScreen displays settlements and Complete/Cancel buttons', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo();
    final membersRepo = _FakeMembersRepo();
    final repo = _FakeReconciledRepo();
    addTearDown(authRepo.dispose);

    await repo.createSettlement(
      flatId: 'flat-1',
      fromMemberId: 'm-a',
      toMemberId: 'm-b',
      amount: const Money.fromPaise(60000),
      reference: 'UTR-99',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          memberOutstandingBalancesRepositoryProvider.overrideWithValue(repo),
          settlementsRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: SettlementHistoryScreen(flatId: 'flat-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Member A → Owner B'), findsOneWidget);
    expect(find.text('₹600'), findsOneWidget);
    expect(find.text('Verify'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);
  });

  testWidgets('FlatBalancesScreen shows Suggested Settlements and navigates with prefill', (
    tester,
  ) async {
    final authRepo = _FakeAuthRepo();
    final membersRepo = _FakeMembersRepo();
    final repo = _FakeReconciledRepo();
    addTearDown(authRepo.dispose);

    final router = GoRouter(
      initialLocation: '/flats/flat-1/balances',
      routes: [
        GoRoute(
          path: '/flats/:flatId/balances',
          builder: (_, state) =>
              FlatBalancesScreen(flatId: state.pathParameters['flatId']!),
        ),
        GoRoute(
          path: '/flats/:flatId/settlements/new',
          builder: (_, state) => CreateSettlementScreen(
            flatId: state.pathParameters['flatId']!,
            initialToMemberId: state.uri.queryParameters['toMemberId'],
            initialAmountPaise: int.tryParse(
              state.uri.queryParameters['amountPaise'] ?? '',
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          membersRepositoryProvider.overrideWithValue(membersRepo),
          memberOutstandingBalancesRepositoryProvider.overrideWithValue(repo),
          settlementsRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Suggested Settlements'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
    expect(find.text('Member A → Owner B'), findsOneWidget);
    expect(find.text('Pay ₹1000.00'), findsOneWidget);

    await tester.tap(find.text('Pay ₹1000.00'));
    await tester.pumpAndSettle();

    expect(find.text('Record Settlement'), findsOneWidget);
    expect(find.text('1000'), findsOneWidget);
  });

  test('settlementSuggestionsProvider refreshes when settlement completes', () async {
    final repo = _FakeReconciledRepo();
    final container = ProviderContainer(
      overrides: [
        memberOutstandingBalancesRepositoryProvider.overrideWithValue(repo),
        settlementsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await container.read(outstandingBalancesForFlatProvider('flat-1').future);
    var suggestions =
        container.read(settlementSuggestionsProvider('flat-1')).value!;
    expect(suggestions.single.amountPaise, 100000);

    final ctrl = container.read(settlementsControllerProvider.notifier);
    final created = await ctrl.createSettlement(
      flatId: 'flat-1',
      fromMemberId: 'm-a',
      toMemberId: 'm-b',
      amount: const Money.fromPaise(60000),
    );

    // Pending settlement must NOT change suggested amount.
    await container.read(outstandingBalancesForFlatProvider('flat-1').future);
    suggestions =
        container.read(settlementSuggestionsProvider('flat-1')).value!;
    expect(suggestions.single.amountPaise, 100000);

    // Completed settlement updates suggested amount to 40000 paise.
    await ctrl.completeSettlement(flatId: 'flat-1', settlementId: created!.id);
    await container.read(outstandingBalancesForFlatProvider('flat-1').future);
    suggestions =
        container.read(settlementSuggestionsProvider('flat-1')).value!;
    expect(suggestions.single.amountPaise, 40000);
  });
}
