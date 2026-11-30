import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_transactions_repository.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_balance.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_transaction.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_transactions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePersonalTransactionsRepo implements PersonalTransactionsRepository {
  final List<PersonalTransaction> _items = [];
  bool failNext = false;
  bool failBalances = false;

  @override
  Future<Result<List<PersonalTransaction>>> getTransactions(
    String flatId,
  ) async {
    return Success<List<PersonalTransaction>>(
      _items.where((t) => t.flatId == flatId).toList(growable: false),
    );
  }

  @override
  Future<Result<List<PersonalBalance>>> getPersonalBalances(
    String flatId,
  ) async {
    if (failBalances) {
      return const Failure<List<PersonalBalance>>(
        NetworkError(
          userMessage: 'Unable to load personal balances.',
          developerMessage: 'Simulated server error',
        ),
      );
    }
    final given = <String, int>{};
    final received = <String, int>{};
    final members = <String>{};
    for (final tx in _items.where((t) => t.flatId == flatId)) {
      members.add(tx.fromMemberId);
      members.add(tx.toMemberId);
      if (tx.status.isRecorded) {
        given[tx.fromMemberId] = (given[tx.fromMemberId] ?? 0) + tx.amountPaise;
        received[tx.toMemberId] =
            (received[tx.toMemberId] ?? 0) + tx.amountPaise;
      }
    }
    final list = members.map((m) {
      final g = given[m] ?? 0;
      final r = received[m] ?? 0;
      return PersonalBalance(
        flatId: flatId,
        memberId: m,
        moneyGivenPaise: g,
        moneyReceivedPaise: r,
        balancePaise: r - g,
      );
    }).toList()
      ..sort((a, b) => a.memberId.compareTo(b.memberId));
    return Success<List<PersonalBalance>>(list);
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
    final validation = PersonalTransactionValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      occurredAt: occurredAt,
    );
    if (validation.isFailure) {
      return Failure<PersonalTransaction>(validation.failureOrNull!);
    }
    if (failNext) {
      failNext = false;
      return const Failure<PersonalTransaction>(
        AuthorizationError(
          userMessage: 'Not authorized.',
          developerMessage: 'Simulated RPC authorization error',
        ),
      );
    }
    final now = DateTime.utc(2026, 11, 30, 12, 0);
    final tx = PersonalTransaction(
      id: 'pt-${_items.length + 1}',
      flatId: flatId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      status: PersonalTransactionStatus.recorded,
      occurredAt: occurredAt ?? now,
      createdBy: 'u-rahul',
      createdAt: now,
      updatedAt: now,
    );
    _items.insert(0, tx);
    return Success<PersonalTransaction>(tx);
  }

  @override
  Future<Result<PersonalTransaction>> cancelTransaction(
    String transactionId,
  ) async {
    final idx = _items.indexWhere((t) => t.id == transactionId);
    if (idx < 0) {
      return const Failure<PersonalTransaction>(
        ValidationError(
          userMessage: 'Transaction not found.',
          developerMessage: 'Missing transactionId',
        ),
      );
    }
    final old = _items[idx];
    if (old.status.isCancelled) {
      return const Failure<PersonalTransaction>(
        ValidationError(
          userMessage: 'Transaction is already cancelled.',
          developerMessage: 'Already CANCELLED',
        ),
      );
    }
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
    _items[idx] = updated;
    return Success<PersonalTransaction>(updated);
  }
}

void main() {
  group('PersonalTransaction model & validators', () {
    test('serializes Rahul -> Devant ₹1000 as exact 100000 integer paise', () {
      final parsed = PersonalTransaction.fromJson({
        'id': 'pt-1',
        'flat_id': 'flat-1',
        'from_member_id': 'm-rahul',
        'to_member_id': 'm-devant',
        'amount_paise': 100000,
        'description': 'Rahul -> Devant ₹1000',
        'status': 'RECORDED',
        'occurred_at': '2026-11-30T10:00:00Z',
        'created_by': 'u-rahul',
        'created_at': '2026-11-30T10:00:00Z',
        'updated_at': '2026-11-30T10:00:00Z',
      });

      expect(parsed.isSuccess, isTrue);
      final tx = parsed.valueOrNull!;
      expect(tx.fromMemberId, 'm-rahul');
      expect(tx.toMemberId, 'm-devant');
      expect(tx.amountPaise, 100000);
      expect(tx.amount.formatInr(), '₹1000.00');
      expect(tx.status, PersonalTransactionStatus.recorded);
    });

    test('rejects self-transfer, zero/negative amount, and future timestamp', () {
      expect(
        PersonalTransactionValidators.validateCreate(
          fromMemberId: 'm-rahul',
          toMemberId: 'm-rahul',
          amountPaise: 100000,
        ).isFailure,
        isTrue,
      );
      expect(
        PersonalTransactionValidators.validateCreate(
          fromMemberId: 'm-rahul',
          toMemberId: 'm-devant',
          amountPaise: 0,
        ).isFailure,
        isTrue,
      );
      expect(
        PersonalTransactionValidators.validateCreate(
          fromMemberId: 'm-rahul',
          toMemberId: 'm-devant',
          amountPaise: -500,
        ).isFailure,
        isTrue,
      );
      expect(
        PersonalTransactionValidators.validateCreate(
          fromMemberId: 'm-rahul',
          toMemberId: 'm-devant',
          amountPaise: 1000,
          occurredAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ).isFailure,
        isTrue,
      );
    });
  });

  group('PersonalTransactionsController & providers', () {
    test('creates Rahul -> Devant ₹1000, filters myPersonalTransactionsProvider, cancels, and handles errors', () async {
      final repo = _FakePersonalTransactionsRepo();
      final container = ProviderContainer(
        overrides: [
          personalTransactionsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(personalTransactionsControllerProvider.notifier);

      final created = await ctrl.createTransaction(
        flatId: 'flat-1',
        fromMemberId: 'm-rahul',
        toMemberId: 'm-devant',
        amountPaise: 100000,
        description: 'Personal loan',
      );
      expect(created, isNotNull);
      expect(created!.amountPaise, 100000);

      // Also add another transaction between m-owner and m-admin
      await ctrl.createTransaction(
        flatId: 'flat-1',
        fromMemberId: 'm-owner',
        toMemberId: 'm-admin',
        amountPaise: 50000,
      );

      final all =
          await container.read(flatPersonalTransactionsProvider('flat-1').future);
      expect(all.length, 2);

      final devants = container
          .read(
            myPersonalTransactionsProvider(
              (flatId: 'flat-1', memberId: 'm-devant'),
            ),
          )
          .value!;
      expect(devants.length, 1);
      expect(devants.single.amountPaise, 100000);

      // Cancel lifecycle
      final cancelled = await ctrl.cancelTransaction(
        flatId: 'flat-1',
        transactionId: created.id,
      );
      expect(cancelled, isNotNull);
      expect(cancelled!.status, PersonalTransactionStatus.cancelled);

      // Double cancel rejected
      final doubleCancel = await ctrl.cancelTransaction(
        flatId: 'flat-1',
        transactionId: created.id,
      );
      expect(doubleCancel, isNull);
      expect(
        container.read(personalTransactionsControllerProvider).failure,
        isA<ValidationError>(),
      );

      // Authorization error handling
      repo.failNext = true;
      final authFail = await ctrl.createTransaction(
        flatId: 'flat-1',
        fromMemberId: 'm-rahul',
        toMemberId: 'm-devant',
        amountPaise: 20000,
      );
      expect(authFail, isNull);
      expect(
        container.read(personalTransactionsControllerProvider).failure,
        isA<AuthorizationError>(),
      );
    });
  });

  group('PersonalBalance model & personalBalancesProvider', () {
    test('parses/serializes JSON and exposes positive/negative/zero helpers', () {
      final bal = PersonalBalance.fromJson({
        'flat_id': 'flat-1',
        'member_id': 'm-devant',
        'money_given_paise': 40000,
        'money_received_paise': 100000,
        'balance_paise': 60000,
      });
      expect(bal.balancePaise, 60000);
      expect(bal.isOwed, isTrue);
      expect(bal.owes, isFalse);
      expect(bal.isSettled, isFalse);
      expect(bal.toJson()['balance_paise'], 60000);

      const zero = PersonalBalance(
        flatId: 'flat-1',
        memberId: 'm-zero',
        moneyGivenPaise: 0,
        moneyReceivedPaise: 0,
        balancePaise: 0,
      );
      expect(zero.isSettled, isTrue);
    });

    test('Rahul -> Devant ₹1000 produces -100000 / +100000 and refreshes on create/cancel/error', () async {
      final repo = _FakePersonalTransactionsRepo();
      final container = ProviderContainer(
        overrides: [
          personalTransactionsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      // Empty flat
      expect(
        await container.read(personalBalancesProvider('flat-1').future),
        isEmpty,
      );

      final ctrl = container.read(personalTransactionsControllerProvider.notifier);
      final tx = await ctrl.createTransaction(
        flatId: 'flat-1',
        fromMemberId: 'm-rahul',
        toMemberId: 'm-devant',
        amountPaise: 100000,
      );

      var balances =
          await container.read(personalBalancesProvider('flat-1').future);
      final rahul = balances.firstWhere((b) => b.memberId == 'm-rahul');
      final devant = balances.firstWhere((b) => b.memberId == 'm-devant');
      expect(rahul.balancePaise, -100000);
      expect(rahul.owes, isTrue);
      expect(devant.balancePaise, 100000);
      expect(devant.isOwed, isTrue);

      // Cancel -> invalidated balances return to 0
      await ctrl.cancelTransaction(flatId: 'flat-1', transactionId: tx!.id);
      balances =
          await container.read(personalBalancesProvider('flat-1').future);
      expect(balances.every((b) => b.balancePaise == 0), isTrue);

      // Server error propagation
      repo.failBalances = true;
      final errContainer = ProviderContainer(
        overrides: [
          personalTransactionsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(errContainer.dispose);
      final errSub = errContainer.listen(
        personalBalancesProvider('flat-1'),
        (_, _) {},
      );
      addTearDown(errSub.close);
      await Future<void>.delayed(Duration.zero);
      expect(
        errContainer.read(personalBalancesProvider('flat-1')).error,
        isA<NetworkError>(),
      );
    });
  });
}
