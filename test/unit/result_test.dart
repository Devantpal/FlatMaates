import 'package:flatmaates/core/constants/app_environment.dart';
import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result & AppFailure', () {
    test('Success folds and maps values cleanly', () {
      const Result<int> result = Success<int>(42);

      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 42);
      expect(result.failureOrNull, isNull);

      final mapped = result.map((v) => v * 2);
      expect(mapped.valueOrNull, 84);
    });

    test('Failure exposes human-readable message and preserves failure on map', () {
      const failure = ValidationError(
        userMessage: 'Amount must be greater than zero.',
        developerMessage: 'amountPaise <= 0',
      );
      const Result<int> result = Failure<int>(failure);

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<ValidationError>());
      expect(result.map((v) => v + 1).failureOrNull, failure);

      final text = result.fold(
        onSuccess: (v) => 'ok:$v',
        onFailure: (f) => f.userMessage,
      );
      expect(text, 'Amount must be greater than zero.');
    });
  });

  group('EnvConfig', () {
    test('parses supported environments safely', () {
      expect(AppEnvironment.fromString('development'), AppEnvironment.development);
      expect(AppEnvironment.fromString('staging'), AppEnvironment.staging);
      expect(AppEnvironment.fromString('production'), AppEnvironment.production);
      expect(AppEnvironment.fromString('unknown'), AppEnvironment.development);
    });
  });
}
