import 'package:flatmaates/features/auth/domain/auth_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthValidators', () {
    test('validates full name', () {
      expect(AuthValidators.validateFullName(null), isNotNull);
      expect(AuthValidators.validateFullName('  '), isNotNull);
      expect(AuthValidators.validateFullName('A'), isNotNull);
      expect(AuthValidators.validateFullName('Devant'), isNull);
    });

    test('validates email format', () {
      expect(AuthValidators.validateEmail(null), isNotNull);
      expect(AuthValidators.validateEmail(''), isNotNull);
      expect(AuthValidators.validateEmail('not-an-email'), isNotNull);
      expect(AuthValidators.validateEmail('user@flatmaates.com'), isNull);
    });

    test('validates password minimum length', () {
      expect(AuthValidators.validatePassword(null), isNotNull);
      expect(AuthValidators.validatePassword('1234567'), isNotNull);
      expect(AuthValidators.validatePassword('12345678'), isNull);
    });

    test('validates password confirmation', () {
      expect(AuthValidators.validateConfirmPassword('', '12345678'), isNotNull);
      expect(
        AuthValidators.validateConfirmPassword('12345679', '12345678'),
        'Passwords do not match.',
      );
      expect(
        AuthValidators.validateConfirmPassword('12345678', '12345678'),
        isNull,
      );
    });
  });
}
