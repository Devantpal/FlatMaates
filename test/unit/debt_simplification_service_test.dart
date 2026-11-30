import 'package:flatmaates/features/settlements/application/debt_simplification_service.dart';
import 'package:flatmaates/features/settlements/domain/member_outstanding_balance_models.dart';
import 'package:flatmaates/features/settlements/domain/settlement_suggestion.dart';
import 'package:flutter_test/flutter_test.dart';

MemberOutstandingBalance _bal(String memberId, int outstandingPaise) {
  return MemberOutstandingBalance(
    flatId: 'flat-1',
    memberId: memberId,
    ledgerCreditPaise: outstandingPaise > 0 ? outstandingPaise : 0,
    ledgerDebitPaise: outstandingPaise < 0 ? -outstandingPaise : 0,
    ledgerBalancePaise: outstandingPaise,
    settlementPaidPaise: 0,
    settlementReceivedPaise: 0,
    outstandingBalancePaise: outstandingPaise,
  );
}

void _assertBalancesResolveToZero(
  List<MemberOutstandingBalance> balances,
  List<SettlementSuggestion> suggestions,
) {
  final netByMember = <String, int>{
    for (final b in balances) b.memberId: b.outstandingBalancePaise,
  };

  for (final s in suggestions) {
    expect(s.amountPaise, greaterThan(0));
    expect(s.fromMemberId, isNot(s.toMemberId));
    netByMember[s.fromMemberId] = (netByMember[s.fromMemberId] ?? 0) + s.amountPaise;
    netByMember[s.toMemberId] = (netByMember[s.toMemberId] ?? 0) - s.amountPaise;
  }

  for (final entry in netByMember.entries) {
    expect(
      entry.value,
      0,
      reason: 'Member ${entry.key} did not resolve to zero.',
    );
  }
}

void main() {
  const service = DebtSimplificationService();

  group('DebtSimplificationService', () {
    test('TEST 1: single debtor and single creditor (A -1000, B +1000)', () {
      final balances = [_bal('A', -1000), _bal('B', 1000)];
      final suggestions = service.simplify(balances);

      expect(suggestions, const [
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'B', amountPaise: 1000),
      ]);
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('TEST 2: one debtor, two creditors (A -1000, B +700, C +300)', () {
      final balances = [_bal('A', -1000), _bal('B', 700), _bal('C', 300)];
      final suggestions = service.simplify(balances);

      expect(suggestions, const [
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'B', amountPaise: 700),
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'C', amountPaise: 300),
      ]);
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('TEST 3: two debtors, two creditors (A -1000, B -500, C +1200, D +300)', () {
      final balances = [
        _bal('A', -1000),
        _bal('B', -500),
        _bal('C', 1200),
        _bal('D', 300),
      ];
      final suggestions = service.simplify(balances);

      final totalSuggested =
          suggestions.fold<int>(0, (sum, s) => sum + s.amountPaise);
      expect(totalSuggested, 1500);
      expect(suggestions, const [
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'C', amountPaise: 1000),
        SettlementSuggestion(fromMemberId: 'B', toMemberId: 'C', amountPaise: 200),
        SettlementSuggestion(fromMemberId: 'B', toMemberId: 'D', amountPaise: 300),
      ]);
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('TEST 4: all zero balances produce no suggestions (A 0, B 0)', () {
      final suggestions = service.simplify([_bal('A', 0), _bal('B', 0)]);
      expect(suggestions, isEmpty);
    });

    test('TEST 5: one debtor, two creditors produces 2 transfers (A -1000, B +400, C +600)', () {
      final balances = [_bal('A', -1000), _bal('B', 400), _bal('C', 600)];
      final suggestions = service.simplify(balances);

      expect(suggestions.length, 2);
      expect(suggestions, const [
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'C', amountPaise: 600),
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'B', amountPaise: 400),
      ]);
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('TEST 6: zero-balance member is ignored (A -500, B +500, C 0)', () {
      final balances = [_bal('A', -500), _bal('B', 500), _bal('C', 0)];
      final suggestions = service.simplify(balances);

      expect(suggestions.length, 1);
      expect(suggestions, const [
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'B', amountPaise: 500),
      ]);
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('TEST 7: multiple debtors and creditors with unequal amounts', () {
      final balances = [
        _bal('m1', -2500),
        _bal('m2', -1500),
        _bal('m3', -1000),
        _bal('m4', 3200),
        _bal('m5', 1800),
      ];
      final suggestions = service.simplify(balances);

      final totalSuggested =
          suggestions.fold<int>(0, (sum, s) => sum + s.amountPaise);
      expect(totalSuggested, 5000);
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('TEST 8: five-member flat settles cleanly', () {
      final balances = [
        _bal('u1', -12000),
        _bal('u2', -8000),
        _bal('u3', 0),
        _bal('u4', 15000),
        _bal('u5', 5000),
      ];
      final suggestions = service.simplify(balances);

      expect(
        suggestions.fold<int>(0, (sum, s) => sum + s.amountPaise),
        20000,
      );
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('TEST 9: already settled flat returns empty list', () {
      final balances = [
        _bal('u1', 0),
        _bal('u2', 0),
        _bal('u3', 0),
      ];
      expect(service.simplify(balances), isEmpty);
      expect(service.simplify(const []), isEmpty);
    });

    test('TEST 10: determinism for identical input ordering', () {
      final balances = [
        _bal('A', -1000),
        _bal('B', -500),
        _bal('C', 750),
        _bal('D', 750),
      ];
      final first = service.simplify(balances);
      final second = service.simplify(balances);

      expect(first, equals(second));
    });

    test('TEST 11: determinism when input ordering changes (stable memberId tie-break)', () {
      final order1 = [
        _bal('B', -500),
        _bal('A', -500),
        _bal('D', 500),
        _bal('C', 500),
      ];
      final order2 = [
        _bal('C', 500),
        _bal('A', -500),
        _bal('D', 500),
        _bal('B', -500),
      ];

      final res1 = service.simplify(order1);
      final res2 = service.simplify(order2);

      expect(res1, equals(res2));
      expect(res1, const [
        SettlementSuggestion(fromMemberId: 'A', toMemberId: 'C', amountPaise: 500),
        SettlementSuggestion(fromMemberId: 'B', toMemberId: 'D', amountPaise: 500),
      ]);
      _assertBalancesResolveToZero(order1, res1);
    });

    test('TEST 12: exact paise-level values without rounding (₹10.01, ₹20.03, ₹30.04)', () {
      final balances = [
        _bal('A', 1001),
        _bal('B', 2003),
        _bal('C', -3004),
      ];
      final suggestions = service.simplify(balances);

      expect(suggestions, const [
        SettlementSuggestion(fromMemberId: 'C', toMemberId: 'B', amountPaise: 2003),
        SettlementSuggestion(fromMemberId: 'C', toMemberId: 'A', amountPaise: 1001),
      ]);
      _assertBalancesResolveToZero(balances, suggestions);
    });

    test('throws ArgumentError if input balances do not sum to zero', () {
      expect(
        () => service.simplify([_bal('A', -1000), _bal('B', 900)]),
        throwsArgumentError,
      );
    });
  });
}
