import 'dart:io';

import 'package:drift/native.dart';
import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/data/local/database.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_repayments_repository.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_transactions_repository.dart';
import 'package:flatmaates/features/personal_ledger/data/supabase_personal_repayments_repository.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_balance.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_outstanding.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_repayment.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_transaction.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_repayments_providers.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_transactions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _FakePersonalTransactionsRepo implements PersonalTransactionsRepository {
  int getTransactionsCalls = 0;
  int getPersonalBalancesCalls = 0;

  @override
  Future<Result<List<PersonalTransaction>>> getTransactions(
    String flatId,
  ) async {
    getTransactionsCalls++;
    return Success<List<PersonalTransaction>>([
      PersonalTransaction(
        id: 'tx-1',
        flatId: flatId,
        fromMemberId: 'rahul',
        toMemberId: 'devant',
        amountPaise: 100000,
        status: PersonalTransactionStatus.recorded,
        occurredAt: DateTime.utc(2026, 11, 1),
        createdBy: 'u-rahul',
        createdAt: DateTime.utc(2026, 11, 1),
        updatedAt: DateTime.utc(2026, 11, 1),
      ),
    ]);
  }

  @override
  Future<Result<List<PersonalBalance>>> getPersonalBalances(
    String flatId,
  ) async {
    getPersonalBalancesCalls++;
    return Success<List<PersonalBalance>>([
      PersonalBalance(
        flatId: flatId,
        memberId: 'rahul',
        moneyGivenPaise: 100000,
        moneyReceivedPaise: 0,
        balancePaise: -100000,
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
    throw UnimplementedError();
  }

  @override
  Future<Result<PersonalTransaction>> cancelTransaction(
    String transactionId,
  ) async {
    throw UnimplementedError();
  }
}

class _FakePersonalRepaymentsRepo implements PersonalRepaymentsRepository {
  final List<PersonalRepayment> _items = [];
  int outstandingPaise = 100000; // Rahul owes Devant ₹1000
  int getRepaymentsCalls = 0;
  int getOutstandingCalls = 0;
  AppFailure? nextFailure;

  @override
  Future<Result<List<PersonalRepayment>>> getPersonalRepayments(
    String flatId,
  ) async {
    getRepaymentsCalls++;
    if (nextFailure != null) {
      final f = nextFailure!;
      nextFailure = null;
      return Failure<List<PersonalRepayment>>(f);
    }
    return Success<List<PersonalRepayment>>(
      _items.where((r) => r.flatId == flatId).toList(growable: false),
    );
  }

  @override
  Future<Result<List<PersonalOutstanding>>> getPersonalOutstandingBalances(
    String flatId,
  ) async {
    getOutstandingCalls++;
    if (outstandingPaise <= 0) {
      return const Success<List<PersonalOutstanding>>(<PersonalOutstanding>[]);
    }
    return Success<List<PersonalOutstanding>>([
      PersonalOutstanding(
        flatId: flatId,
        debtorMemberId: 'rahul',
        creditorMemberId: 'devant',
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
    if (nextFailure != null) {
      final f = nextFailure!;
      nextFailure = null;
      return Failure<PersonalRepayment>(f);
    }
    final validation = PersonalRepaymentValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      occurredAt: occurredAt,
    );
    if (validation.isFailure) {
      return Failure<PersonalRepayment>(validation.failureOrNull!);
    }
    if (amountPaise > outstandingPaise) {
      return const Failure<PersonalRepayment>(
        BusinessRuleError(
          userMessage:
              'Repayment exceeds the current outstanding amount. Refresh the balance and try again.',
          developerMessage: 'over repayment',
        ),
      );
    }
    outstandingPaise -= amountPaise;
    final now = DateTime.utc(2026, 11, 30, 12);
    final rep = PersonalRepayment(
      id: 'rep-${_items.length + 1}',
      flatId: flatId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      status: PersonalRepaymentStatus.recorded,
      occurredAt: occurredAt ?? now,
      createdBy: 'u-$fromMemberId',
      createdAt: now,
      updatedAt: now,
    );
    _items.insert(0, rep);
    return Success<PersonalRepayment>(rep);
  }

  @override
  Future<Result<PersonalRepayment>> cancelPersonalRepayment(
    String repaymentId,
  ) async {
    final idx = _items.indexWhere((r) => r.id == repaymentId);
    if (idx < 0) {
      return const Failure<PersonalRepayment>(
        BusinessRuleError(
          userMessage: 'This personal repayment could not be found.',
          developerMessage: 'not found',
        ),
      );
    }
    final existing = _items[idx];
    if (existing.status.isCancelled) {
      return const Failure<PersonalRepayment>(
        BusinessRuleError(
          userMessage: 'This personal repayment has already been cancelled.',
          developerMessage: 'already cancelled',
        ),
      );
    }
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
    _items[idx] = cancelled;
    return Success<PersonalRepayment>(cancelled);
  }
}

void main() {
  group('PersonalRepayment & PersonalOutstanding models', () {
    test('parses valid JSON, status, UTC timestamps, and integer paise', () {
      final res = PersonalRepayment.fromJson({
        'id': 'rep-1',
        'flat_id': 'flat-1',
        'from_member_id': 'rahul',
        'to_member_id': 'devant',
        'amount_paise': 40000,
        'description': 'UPI repayment',
        'status': 'RECORDED',
        'occurred_at': '2026-11-30T10:15:30+05:30',
        'created_by': 'u-rahul',
        'created_at': '2026-11-30T04:45:30Z',
        'updated_at': '2026-11-30T04:45:30Z',
      });

      expect(res.isSuccess, isTrue);
      final rep = res.valueOrNull!;
      expect(rep.amountPaise, 40000);
      expect(rep.status, PersonalRepaymentStatus.recorded);
      expect(rep.occurredAt.isUtc, isTrue);
      expect(rep.occurredAt, DateTime.utc(2026, 11, 30, 4, 45, 30));
      expect(rep.fromMemberId, 'rahul');
      expect(rep.toMemberId, 'devant');
    });

    test('parses CANCELLED status and rejects invalid status or non-positive paise', () {
      final cancelled = PersonalRepayment.fromJson({
        'id': 'rep-2',
        'flat_id': 'flat-1',
        'from_member_id': 'rahul',
        'to_member_id': 'devant',
        'amount_paise': 1,
        'status': 'CANCELLED',
        'occurred_at': '2026-11-30T04:45:30Z',
        'created_by': 'u-rahul',
        'created_at': '2026-11-30T04:45:30Z',
        'updated_at': '2026-11-30T04:45:30Z',
      });
      expect(cancelled.isSuccess, isTrue);
      expect(cancelled.valueOrNull!.status, PersonalRepaymentStatus.cancelled);

      final badStatus = PersonalRepayment.fromJson({
        'id': 'rep-3',
        'flat_id': 'flat-1',
        'from_member_id': 'rahul',
        'to_member_id': 'devant',
        'amount_paise': 100,
        'status': 'PENDING',
        'occurred_at': '2026-11-30T04:45:30Z',
        'created_by': 'u-rahul',
        'created_at': '2026-11-30T04:45:30Z',
        'updated_at': '2026-11-30T04:45:30Z',
      });
      expect(badStatus.isFailure, isTrue);

      final zeroAmount = PersonalRepayment.fromJson({
        'id': 'rep-4',
        'flat_id': 'flat-1',
        'from_member_id': 'rahul',
        'to_member_id': 'devant',
        'amount_paise': 0,
        'status': 'RECORDED',
        'occurred_at': '2026-11-30T04:45:30Z',
        'created_by': 'u-rahul',
        'created_at': '2026-11-30T04:45:30Z',
        'updated_at': '2026-11-30T04:45:30Z',
      });
      expect(zeroAmount.isFailure, isTrue);
    });

    test('PersonalOutstanding preserves debtor/creditor direction', () {
      final res = PersonalOutstanding.fromJson({
        'flat_id': 'flat-1',
        'debtor_member_id': 'rahul',
        'creditor_member_id': 'devant',
        'outstanding_paise': 60000,
      });
      expect(res.isSuccess, isTrue);
      final out = res.valueOrNull!;
      expect(out.debtorMemberId, 'rahul');
      expect(out.creditorMemberId, 'devant');
      expect(out.outstandingPaise, 60000);
      expect(out.outstanding.paise, 60000);
    });
  });

  group('Money integer paise conversions & validation', () {
    test('converts ₹1, ₹1000, ₹0.01 to integer paise and rejects invalid amounts', () {
      expect(Money.fromRupees(1).paise, 100);
      expect(Money.fromRupees(1000).paise, 100000);
      expect(Money.fromRupees(0, paise: 1).paise, 1);

      expect(() => Money.fromRupees(0, paise: 100), throwsArgumentError);
      expect(() => Money.fromRupees(0, paise: -1), throwsArgumentError);

      expect(
        PersonalRepaymentValidators.validateCreate(
          fromMemberId: 'rahul',
          toMemberId: 'devant',
          amountPaise: 0,
        ).isFailure,
        isTrue,
      );
      expect(
        PersonalRepaymentValidators.validateCreate(
          fromMemberId: 'rahul',
          toMemberId: 'devant',
          amountPaise: -100,
        ).isFailure,
        isTrue,
      );
    });
  });

  group('SupabasePersonalRepaymentsRepository error mapping & offline cache', () {
    test('maps backend errors to safe application failures without raw SQL', () {
      AppFailure mapMsg(String message, [String code = 'P0001']) =>
          SupabasePersonalRepaymentsRepository.mapError(
            sb.PostgrestException(message: message, code: code),
            StackTrace.current,
            context: 'test',
          );

      expect(mapMsg('Authentication required', '42501'), isA<AuthenticationError>());
      expect(mapMsg('Active flat membership required', '42501'), isA<AuthorizationError>());
      expect(mapMsg('Payer must be an active member of the same flat', '42501'), isA<ValidationError>());
      expect(mapMsg('Payer and receiver must be different members', '22023'), isA<ValidationError>());
      expect(mapMsg('Personal repayment amount must be positive', '22023'), isA<ValidationError>());

      final over = mapMsg('Repayment amount (60100 paise) exceeds outstanding balance (60000 paise)');
      expect(over, isA<BusinessRuleError>());
      expect(
        over.userMessage,
        'Repayment exceeds the current outstanding amount. Refresh the balance and try again.',
      );

      expect(mapMsg('Personal repayment not found', 'P0002'), isA<BusinessRuleError>());
      expect(mapMsg('Only RECORDED personal repayments can be cancelled (got CANCELLED)'), isA<BusinessRuleError>());
      expect(mapMsg('Only OWNER, ADMIN, or the creator can cancel this personal repayment', '42501'), isA<AuthorizationError>());

      final net = SupabasePersonalRepaymentsRepository.mapError(
        const SocketException('Failed host lookup'),
        StackTrace.current,
        context: 'test',
      );
      expect(net, isA<NetworkError>());

      final unknown = mapMsg('internal pg trigger error xyz', 'XX000');
      expect(unknown, isA<DatabaseError>());
      expect(unknown.userMessage.contains('internal pg'), isFalse);
    });

    test('offline client reads Drift cache and blocks repayment mutations', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      expect(db.schemaVersion, greaterThanOrEqualTo(17));

      final now = DateTime.utc(2026, 11, 30, 12);
      await db.into(db.cachedPersonalRepayments).insert(
            CachedPersonalRepaymentsCompanion.insert(
              id: 'rep-cached-1',
              flatId: 'flat-1',
              fromMemberId: 'rahul',
              toMemberId: 'devant',
              amountPaise: 40000,
              status: 'RECORDED',
              occurredAt: now,
              createdBy: 'u-rahul',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db.into(db.cachedPersonalOutstandingBalances).insert(
            CachedPersonalOutstandingBalancesCompanion.insert(
              flatId: 'flat-1',
              debtorMemberId: 'rahul',
              creditorMemberId: 'devant',
              outstandingPaise: 60000,
              cachedAt: now,
            ),
          );

      final repo = SupabasePersonalRepaymentsRepository(null, db);
      final reps = await repo.getPersonalRepayments('flat-1');
      expect(reps.isSuccess, isTrue);
      expect(reps.valueOrNull!.single.amountPaise, 40000);

      final out = await repo.getPersonalOutstandingBalances('flat-1');
      expect(out.isSuccess, isTrue);
      expect(out.valueOrNull!.single.debtorMemberId, 'rahul');
      expect(out.valueOrNull!.single.creditorMemberId, 'devant');
      expect(out.valueOrNull!.single.outstandingPaise, 60000);

      final createOffline = await repo.createPersonalRepayment(
        flatId: 'flat-1',
        fromMemberId: 'rahul',
        toMemberId: 'devant',
        amountPaise: 10000,
      );
      expect(createOffline.isFailure, isTrue);
      expect(createOffline.failureOrNull, isA<NetworkError>());

      final cancelOffline = await repo.cancelPersonalRepayment('rep-cached-1');
      expect(cancelOffline.isFailure, isTrue);
      expect(cancelOffline.failureOrNull, isA<NetworkError>());
    });
  });

  group('Riverpod PersonalRepaymentsController invalidation & lifecycle', () {
    test('create and cancel invalidate all dependent personal providers', () async {
      final txRepo = _FakePersonalTransactionsRepo();
      final repRepo = _FakePersonalRepaymentsRepo();
      final container = ProviderContainer(
        overrides: [
          personalTransactionsRepositoryProvider.overrideWithValue(txRepo),
          personalRepaymentsRepositoryProvider.overrideWithValue(repRepo),
        ],
      );
      addTearDown(container.dispose);

      // Prime all 4 dependent providers
      await container.read(personalRepaymentsProvider('flat-1').future);
      final initialOut = await container.read(
        personalOutstandingBalancesProvider('flat-1').future,
      );
      expect(initialOut.single.outstandingPaise, 100000);
      await container.read(personalBalancesProvider('flat-1').future);
      container.read(
        myPersonalTransactionsProvider((flatId: 'flat-1', memberId: 'rahul')),
      );

      final repsCallsBefore = repRepo.getRepaymentsCalls;
      final outCallsBefore = repRepo.getOutstandingCalls;
      final balCallsBefore = txRepo.getPersonalBalancesCalls;

      // Create ₹400 repayment
      final created = await container
          .read(personalRepaymentsControllerProvider.notifier)
          .createRepayment(
            flatId: 'flat-1',
            fromMemberId: 'rahul',
            toMemberId: 'devant',
            amountPaise: 40000,
          );
      expect(created, isNotNull);
      expect(created!.fromMemberId, 'rahul');
      expect(created.toMemberId, 'devant');

      // Re-reading dependent providers must refetch because they were invalidated
      await container.read(personalRepaymentsProvider('flat-1').future);
      final afterOut = await container.read(
        personalOutstandingBalancesProvider('flat-1').future,
      );
      await container.read(personalBalancesProvider('flat-1').future);

      expect(repRepo.getRepaymentsCalls, greaterThan(repsCallsBefore));
      expect(repRepo.getOutstandingCalls, greaterThan(outCallsBefore));
      expect(txRepo.getPersonalBalancesCalls, greaterThan(balCallsBefore));
      expect(afterOut.single.outstandingPaise, 60000);

      // Over-repayment (> ₹600) is rejected
      final over = await container
          .read(personalRepaymentsControllerProvider.notifier)
          .createRepayment(
            flatId: 'flat-1',
            fromMemberId: 'rahul',
            toMemberId: 'devant',
            amountPaise: 60100,
          );
      expect(over, isNull);
      expect(
        container.read(personalRepaymentsControllerProvider).failure,
        isA<BusinessRuleError>(),
      );

      // Cancel ₹400 repayment restores ₹1000 outstanding and invalidates
      final repsCallsBeforeCancel = repRepo.getRepaymentsCalls;
      final outCallsBeforeCancel = repRepo.getOutstandingCalls;
      final balCallsBeforeCancel = txRepo.getPersonalBalancesCalls;

      final cancelled = await container
          .read(personalRepaymentsControllerProvider.notifier)
          .cancelRepayment(flatId: 'flat-1', repaymentId: created.id);
      expect(cancelled, isNotNull);
      expect(cancelled!.status, PersonalRepaymentStatus.cancelled);

      await container.read(personalRepaymentsProvider('flat-1').future);
      final restoredOut = await container.read(
        personalOutstandingBalancesProvider('flat-1').future,
      );
      await container.read(personalBalancesProvider('flat-1').future);

      expect(repRepo.getRepaymentsCalls, greaterThan(repsCallsBeforeCancel));
      expect(repRepo.getOutstandingCalls, greaterThan(outCallsBeforeCancel));
      expect(txRepo.getPersonalBalancesCalls, greaterThan(balCallsBeforeCancel));
      expect(restoredOut.single.outstandingPaise, 100000);
    });

    test('prevents duplicate in-flight cancellation requests', () async {
      final repRepo = _FakePersonalRepaymentsRepo();
      await repRepo.createPersonalRepayment(
        flatId: 'flat-1',
        fromMemberId: 'rahul',
        toMemberId: 'devant',
        amountPaise: 40000,
      );
      final container = ProviderContainer(
        overrides: [
          personalTransactionsRepositoryProvider
              .overrideWithValue(_FakePersonalTransactionsRepo()),
          personalRepaymentsRepositoryProvider.overrideWithValue(repRepo),
        ],
      );
      addTearDown(container.dispose);

      final notifier =
          container.read(personalRepaymentsControllerProvider.notifier);
      final first = notifier.cancelRepayment(
        flatId: 'flat-1',
        repaymentId: 'rep-1',
      );
      // Immediate second call while first is in-flight is ignored.
      final second = await notifier.cancelRepayment(
        flatId: 'flat-1',
        repaymentId: 'rep-1',
      );
      expect(second, isNull);
      final firstResult = await first;
      expect(firstResult, isNotNull);
      expect(firstResult!.status, PersonalRepaymentStatus.cancelled);
    });

    test('reconciles partial, full, zero-state, and multi-cancellation without altering personalBalancesProvider', () async {
      final txRepo = _FakePersonalTransactionsRepo();
      final repRepo = _FakePersonalRepaymentsRepo();
      final container = ProviderContainer(
        overrides: [
          personalTransactionsRepositoryProvider.overrideWithValue(txRepo),
          personalRepaymentsRepositoryProvider.overrideWithValue(repRepo),
        ],
      );
      addTearDown(container.dispose);

      final notifier =
          container.read(personalRepaymentsControllerProvider.notifier);

      // Partial ₹400 + Full ₹600 -> zero outstanding; personalBalancesProvider stays -100000
      final repA = await notifier.createRepayment(
        flatId: 'flat-1',
        fromMemberId: 'rahul',
        toMemberId: 'devant',
        amountPaise: 40000,
      );
      final repB = await notifier.createRepayment(
        flatId: 'flat-1',
        fromMemberId: 'rahul',
        toMemberId: 'devant',
        amountPaise: 60000,
      );
      expect(
        await container.read(personalOutstandingBalancesProvider('flat-1').future),
        isEmpty,
      );
      expect(
        (await container.read(personalBalancesProvider('flat-1').future))
            .single
            .balancePaise,
        -100000,
      );

      // Cancel repB -> ₹600 restored; cancel repA -> ₹1000 restored
      await notifier.cancelRepayment(flatId: 'flat-1', repaymentId: repB!.id);
      expect(
        (await container
                .read(personalOutstandingBalancesProvider('flat-1').future))
            .single
            .outstandingPaise,
        60000,
      );
      await notifier.cancelRepayment(flatId: 'flat-1', repaymentId: repA!.id);
      expect(
        (await container
                .read(personalOutstandingBalancesProvider('flat-1').future))
            .single
            .outstandingPaise,
        100000,
      );
    });
  });
}
