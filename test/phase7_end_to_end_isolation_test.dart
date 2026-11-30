import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_repayments_repository.dart';
import 'package:flatmaates/features/personal_ledger/data/personal_transactions_repository.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_balance.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_outstanding.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_repayment.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_transaction.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_repayments_providers.dart';
import 'package:flatmaates/features/personal_ledger/providers/personal_transactions_providers.dart';
import 'package:flatmaates/features/settlements/data/member_outstanding_balances_repository.dart';
import 'package:flatmaates/features/settlements/domain/member_outstanding_balance_models.dart';
import 'package:flatmaates/features/settlements/presentation/member_outstanding_balances_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSharedOutstandingRepo implements MemberOutstandingBalancesRepository {
  int fetchCalls = 0;

  @override
  Future<Result<List<MemberOutstandingBalance>>> getOutstandingBalancesForFlat(
    String flatId,
  ) async {
    fetchCalls++;
    return const Success<List<MemberOutstandingBalance>>([
      MemberOutstandingBalance(
        flatId: 'flat-1',
        memberId: 'rahul',
        ledgerCreditPaise: 0,
        ledgerDebitPaise: 40000,
        ledgerBalancePaise: -40000,
        settlementPaidPaise: 0,
        settlementReceivedPaise: 0,
        outstandingBalancePaise: -40000,
      ),
      MemberOutstandingBalance(
        flatId: 'flat-1',
        memberId: 'devant',
        ledgerCreditPaise: 120000,
        ledgerDebitPaise: 40000,
        ledgerBalancePaise: 80000,
        settlementPaidPaise: 0,
        settlementReceivedPaise: 40000,
        outstandingBalancePaise: 40000,
      ),
    ]);
  }

  @override
  Future<Result<MemberOutstandingBalance?>> getOutstandingBalanceForMember({
    required String flatId,
    required String memberId,
  }) async =>
      const Success<MemberOutstandingBalance?>(null);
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
          memberId: 'rahul',
          moneyGivenPaise: 100000,
          moneyReceivedPaise: 0,
          balancePaise: -100000,
        ),
        PersonalBalance(
          flatId: 'flat-1',
          memberId: 'devant',
          moneyGivenPaise: 0,
          moneyReceivedPaise: 100000,
          balancePaise: 100000,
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

class _FakePersonalRepayRepo implements PersonalRepaymentsRepository {
  int outstandingPaise = 100000;
  final List<PersonalRepayment> _reps = [];

  @override
  Future<Result<List<PersonalRepayment>>> getPersonalRepayments(
    String flatId,
  ) async =>
      Success<List<PersonalRepayment>>(_reps.toList(growable: false));

  @override
  Future<Result<List<PersonalOutstanding>>> getPersonalOutstandingBalances(
    String flatId,
  ) async {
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
    outstandingPaise -= amountPaise;
    final now = DateTime.utc(2026, 11, 30, 12);
    final rep = PersonalRepayment(
      id: 'rep-${_reps.length + 1}',
      flatId: flatId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      status: PersonalRepaymentStatus.recorded,
      occurredAt: occurredAt ?? now,
      createdBy: 'u-devant',
      createdAt: now,
      updatedAt: now,
    );
    _reps.add(rep);
    return Success<PersonalRepayment>(rep);
  }

  @override
  Future<Result<PersonalRepayment>> cancelPersonalRepayment(
    String repaymentId,
  ) =>
      throw UnimplementedError();
}

void main() {
  test('Shared outstanding, personal balance, and personal outstanding remain isolated and do not net', () async {
    final sharedRepo = _FakeSharedOutstandingRepo();
    final txRepo = _FakePersonalTxRepo();
    final repRepo = _FakePersonalRepayRepo();

    final container = ProviderContainer(
      overrides: [
        memberOutstandingBalancesRepositoryProvider
            .overrideWithValue(sharedRepo),
        personalTransactionsRepositoryProvider.overrideWithValue(txRepo),
        personalRepaymentsRepositoryProvider.overrideWithValue(repRepo),
      ],
    );
    addTearDown(container.dispose);

    // 1. Shared outstanding = Rahul -40000, Devant +40000
    final sharedBefore = await container.read(
      outstandingBalancesForFlatProvider('flat-1').future,
    );
    expect(sharedBefore.first.outstandingBalancePaise, -40000);
    final sharedCallsBefore = sharedRepo.fetchCalls;

    // 2. Personal repayment of ₹400 reduces personal outstanding to ₹600,
    // leaves transaction-only personal balance at -₹1,000, and does NOT invalidate shared outstanding
    await container
        .read(personalRepaymentsControllerProvider.notifier)
        .createRepayment(
          flatId: 'flat-1',
          fromMemberId: 'rahul',
          toMemberId: 'devant',
          amountPaise: 40000,
        );

    final personalOut = await container.read(
      personalOutstandingBalancesProvider('flat-1').future,
    );
    expect(personalOut.single.outstandingPaise, 60000);

    final personalBal = await container.read(
      personalBalancesProvider('flat-1').future,
    );
    expect(personalBal.first.balancePaise, -100000);

    final sharedAfter = await container.read(
      outstandingBalancesForFlatProvider('flat-1').future,
    );
    expect(sharedAfter.first.outstandingBalancePaise, -40000);
    expect(sharedRepo.fetchCalls, sharedCallsBefore);
  });
}
