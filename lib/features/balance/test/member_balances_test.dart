import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/balance/data/member_balances_repository.dart';
import 'package:flatmaates/features/balance/domain/member_balance.dart';
import 'package:flatmaates/features/balance/presentation/providers/member_balances_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_test/flutter_test.dart';

class _FakeMemberBalancesRepo implements MemberBalancesRepository {
  final List<MemberBalance> items = const [
    MemberBalance(
      flatId: 'flat-1',
      memberId: 'm-devant',
      creditPaise: 120000,
      debitPaise: 40000,
      balancePaise: 80000,
    ),
    MemberBalance(
      flatId: 'flat-1',
      memberId: 'm-a',
      creditPaise: 0,
      debitPaise: 40000,
      balancePaise: -40000,
    ),
    MemberBalance(
      flatId: 'flat-1',
      memberId: 'm-b',
      creditPaise: 0,
      debitPaise: 40000,
      balancePaise: -40000,
    ),
    MemberBalance(
      flatId: 'flat-1',
      memberId: 'm-idle',
      creditPaise: 0,
      debitPaise: 0,
      balancePaise: 0,
    ),
  ];

  @override
  Future<Result<List<MemberBalance>>> getBalancesForFlat(String flatId) async {
    return Success<List<MemberBalance>>(
      items.where((b) => b.flatId == flatId).toList(),
    );
  }

  @override
  Future<Result<MemberBalance?>> getBalanceForMember({
    required String flatId,
    required String memberId,
  }) async {
    final found = items
        .where((b) => b.flatId == flatId && b.memberId == memberId)
        .firstOrNull;
    return Success<MemberBalance?>(found);
  }
}

void main() {
  group('MemberBalance model', () {
    test('parses JSON with integer paise and exposes positive/negative/zero helpers', () {
      final pos = MemberBalance.fromJson({
        'flat_id': 'f1',
        'member_id': 'm1',
        'credit_paise': 120000,
        'debit_paise': 40000,
        'balance_paise': 80000,
      });
      expect(pos.isOwed, isTrue);
      expect(pos.owes, isFalse);
      expect(pos.isSettled, isFalse);

      final neg = MemberBalance.fromJson({
        'flat_id': 'f1',
        'member_id': 'm2',
        'credit_paise': 0,
        'debit_paise': 40000,
        'balance_paise': -40000,
      });
      expect(neg.owes, isTrue);

      final zero = MemberBalance.fromJson({
        'flat_id': 'f1',
        'member_id': 'm3',
        'credit_paise': 0,
        'debit_paise': 0,
        'balance_paise': 0,
      });
      expect(zero.isSettled, isTrue);
    });
  });

  group('MemberBalances providers', () {
    test('loads flat balances with zero-sum invariant and handles empty flats', () async {
      final repo = _FakeMemberBalancesRepo();
      final container = ProviderContainer(
        overrides: [memberBalancesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final balances = await container.read(balancesForFlatProvider('flat-1').future);
      expect(balances, hasLength(4));
      expect(balances.fold<int>(0, (s, b) => s + b.balancePaise), 0);

      final single = await container.read(
        memberBalanceProvider((flatId: 'flat-1', memberId: 'm-devant')).future,
      );
      expect(single?.balancePaise, 80000);

      final empty = await container.read(balancesForFlatProvider('flat-none').future);
      expect(empty, isEmpty);
    });
  });
}
