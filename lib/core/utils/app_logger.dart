import 'dart:developer' as developer;

/// Structured logger for developer diagnostics.
///
/// Never log sensitive credentials, tokens, OTPs, UPI PINs, or raw SMS/notification text.
final class AppLogger {
  const AppLogger._();

  static void info(String message, {String name = 'FlatMaates'}) {
    developer.log(message, name: name, level: 800);
  }

  static void warning(
    String message, {
    String name = 'FlatMaates',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: name,
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(
    String message, {
    String name = 'FlatMaates',
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: name,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
