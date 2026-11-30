import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/settlements/data/member_outstanding_balances_repository.dart';
import 'package:flatmaates/features/settlements/domain/member_outstanding_balance_models.dart';
import 'package:flatmaates/features/settlements/presentation/member_outstanding_balances_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeOutstandingRepo implements MemberOutstandingBalancesRepository {
  final List<MemberOutstandingBalance> items = const [
    MemberOutstandingBalance(
      flatId: 'flat-1',
      memberId: 'm-a',
      ledgerCreditPaise: 0,
      ledgerDebitPaise: 1000,
      ledgerBalancePaise: -1000,
      settlementPaidPaise: 600,
      settlementReceivedPaise: 0,
      outstandingBalancePaise: -400,
    ),
    MemberOutstandingBalance(
      flatId: 'flat-1',
      memberId: 'm-b',
      ledgerCreditPaise: 1000,
      ledgerDebitPaise: 0,
      ledgerBalancePaise: 1000,
      settlementPaidPaise: 0,
      settlementReceivedPaise: 600,
      outstandingBalancePaise: 400,
    ),
  ];

  @override
  Future<Result<List<MemberOutstandingBalance>>> getOutstandingBalancesForFlat(
    String flatId,
  ) async =>
      Success<List<MemberOutstandingBalance>>(
        items.where((b) => b.flatId == flatId).toList(),
      );

  @override
  Future<Result<MemberOutstandingBalance?>> getOutstandingBalanceForMember({
    required String flatId,
    required String memberId,
  }) async =>
      Success<MemberOutstandingBalance?>(
        items
            .where((b) => b.flatId == flatId && b.memberId == memberId)
            .firstOrNull,
      );
}

void main() {
  group('MemberOutstandingBalance', () {
    test('parses JSON and derives outstandingBalancePaise accurately', () {
      final a = MemberOutstandingBalance.fromJson({
        'flat_id': 'f1',
        'member_id': 'm-a',
        'ledger_credit_paise': 0,
        'ledger_debit_paise': 1000,
        'settlement_paid_paise': 600,
        'settlement_received_paise': 0,
      });
      expect(a.ledgerBalancePaise, -1000);
      expect(a.outstandingBalancePaise, -400);
      expect(a.owes, isTrue);

      final settled = MemberOutstandingBalance.fromJson({
        'flat_id': 'f1',
        'member_id': 'm-c',
        'ledger_credit_paise': 500,
        'ledger_debit_paise': 500,
        'settlement_paid_paise': 0,
        'settlement_received_paise': 0,
        'outstanding_balance_paise': 0,
      });
      expect(settled.isSettled, isTrue);
    });
  });

  group('MemberOutstandingBalances providers', () {
    test('loads zero-sum outstanding balances and handles empty flat', () async {
      final repo = _FakeOutstandingRepo();
      final container = ProviderContainer(
        overrides: [
          memberOutstandingBalancesRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final list = await container.read(
        outstandingBalancesForFlatProvider('flat-1').future,
      );
      expect(list, hasLength(2));
      expect(list.fold<int>(0, (s, b) => s + b.outstandingBalancePaise), 0);

      final single = await container.read(
        memberOutstandingBalanceProvider((flatId: 'flat-1', memberId: 'm-a')).future,
      );
      expect(single?.outstandingBalancePaise, -400);

      final empty = await container.read(
        outstandingBalancesForFlatProvider('flat-none').future,
      );
      expect(empty, isEmpty);
    });
  });
}
