import 'package:flatmaates/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money (integer paise)', () {
    test('stores INR amounts in integer paise without floating point', () {
      final rent = Money.fromRupees(100, paise: 50);
      expect(rent.paise, 10050);
      expect(rent.formatInr(), '₹100.50');
    });

    test('supports exact addition, subtraction, and negation', () {
      const a = Money.fromPaise(10050);
      const b = Money.fromPaise(2450);

      expect((a + b).paise, 12500);
      expect((a - b).paise, 7600);
      expect((-b).paise, -2450);
      expect((-b).formatInr(), '-₹24.50');
    });

    test('handles negative rupees with paise correctly', () {
      final negative = Money.fromRupees(-50, paise: 25);
      expect(negative.paise, -5025);
      expect(negative.formatInr(), '-₹50.25');
    });

    test('throws ArgumentError when paise is out of 0..99 range', () {
      expect(() => Money.fromRupees(10, paise: 100), throwsArgumentError);
      expect(() => Money.fromRupees(10, paise: -1), throwsArgumentError);
    });
  });
}
