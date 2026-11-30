/// Base sealed class for all application failures.
///
/// Technical exceptions are mapped into [AppFailure] at data/service boundaries
/// so the UI never displays raw stack traces or database errors.
sealed class AppFailure implements Exception {
  const AppFailure({
    required this.userMessage,
    required this.developerMessage,
    this.code,
    this.cause,
    this.stackTrace,
  });

  /// Safe, human-readable message suitable for displaying to the user.
  final String userMessage;

  /// Detailed technical message for structured developer logs.
  final String developerMessage;

  /// Optional machine-readable error code.
  final String? code;

  /// Underlying exception or error object, if any.
  final Object? cause;

  /// Stack trace captured when the failure occurred.
  final StackTrace? stackTrace;

  @override
  String toString() =>
      '$runtimeType(code: $code, userMessage: $userMessage, developerMessage: $developerMessage)';
}

final class NetworkError extends AppFailure {
  const NetworkError({
    super.userMessage =
        'Unable to connect. Please check your internet connection and try again.',
    required super.developerMessage,
    super.code = 'NETWORK_ERROR',
    super.cause,
    super.stackTrace,
  });
}

final class AuthenticationError extends AppFailure {
  const AuthenticationError({
    super.userMessage = 'Your session has expired. Please sign in again.',
    required super.developerMessage,
    super.code = 'AUTH_ERROR',
    super.cause,
    super.stackTrace,
  });
}

final class AuthorizationError extends AppFailure {
  const AuthorizationError({
    super.userMessage = 'You do not have permission to perform this action.',
    required super.developerMessage,
    super.code = 'FORBIDDEN',
    super.cause,
    super.stackTrace,
  });
}

final class ValidationError extends AppFailure {
  const ValidationError({
    required super.userMessage,
    required super.developerMessage,
    super.code = 'VALIDATION_ERROR',
    super.cause,
    super.stackTrace,
  });
}

final class DatabaseError extends AppFailure {
  const DatabaseError({
    super.userMessage = 'A local data error occurred. Please try again.',
    required super.developerMessage,
    super.code = 'DATABASE_ERROR',
    super.cause,
    super.stackTrace,
  });
}

final class SyncError extends AppFailure {
  const SyncError({
    super.userMessage =
        'Changes are saved locally and will sync when connection is restored.',
    required super.developerMessage,
    super.code = 'SYNC_ERROR',
    super.cause,
    super.stackTrace,
  });
}

final class ConflictError extends AppFailure {
  const ConflictError({
    super.userMessage =
        'This record was updated elsewhere. Please refresh and try again.',
    required super.developerMessage,
    super.code = 'CONFLICT_ERROR',
    super.cause,
    super.stackTrace,
  });
}

final class BusinessRuleError extends AppFailure {
  const BusinessRuleError({
    required super.userMessage,
    required super.developerMessage,
    super.code = 'BUSINESS_RULE_ERROR',
    super.cause,
    super.stackTrace,
  });
}

final class UnknownError extends AppFailure {
  const UnknownError({
    super.userMessage = 'Something went wrong. Please try again.',
    required super.developerMessage,
    super.code = 'UNKNOWN_ERROR',
    super.cause,
    super.stackTrace,
  });
}
