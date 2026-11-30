import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../utils/app_logger.dart';
import 'app_failure.dart';

/// Maps Supabase / PostgREST and network exceptions into typed [AppFailure]s.
final class SupabaseErrorMapper {
  const SupabaseErrorMapper._();

  static AppFailure map(
    Object error,
    StackTrace stackTrace, {
    required String context,
    String fallbackMessage = 'Operation failed. Please try again.',
  }) {
    if (error is SocketException) {
      AppLogger.warning(
        'Network error in $context: ${error.message}',
        name: 'SupabaseErrorMapper',
        error: error,
        stackTrace: stackTrace,
      );
      return NetworkError(
        developerMessage: error.message,
        cause: error,
        stackTrace: stackTrace,
      );
    }

    if (error is TimeoutException) {
      AppLogger.warning(
        'Timeout in $context: ${error.message ?? 'request timed out'}',
        name: 'SupabaseErrorMapper',
        error: error,
        stackTrace: stackTrace,
      );
      return NetworkError(
        userMessage: 'The request timed out. Please check your connection and try again.',
        developerMessage: error.message ?? 'TimeoutException',
        code: 'TIMEOUT',
        cause: error,
        stackTrace: stackTrace,
      );
    }

    if (error is sb.AuthException) {
      AppLogger.warning(
        'AuthException in $context (${error.statusCode}): ${error.message}',
        name: 'SupabaseErrorMapper',
        error: error,
        stackTrace: stackTrace,
      );
      if (error.statusCode == '429') {
        return NetworkError(
          userMessage: 'Too many requests. Please wait a moment and try again.',
          developerMessage: error.message,
          code: '429',
          cause: error,
          stackTrace: stackTrace,
        );
      }
      return AuthenticationError(
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }

    if (error is sb.PostgrestException) {
      AppLogger.warning(
        'PostgrestException in $context (${error.code}): ${error.message}',
        name: 'SupabaseErrorMapper',
        error: error,
        stackTrace: stackTrace,
      );

      final code = error.code ?? '';
      final msg = error.message;
      final lower = msg.toLowerCase();

      if (code == '42501' || lower.contains('permission denied') || lower.contains('row-level security')) {
        if (lower.contains('authentication required')) {
          return AuthenticationError(
            developerMessage: msg,
            code: code,
            cause: error,
            stackTrace: stackTrace,
          );
        }
        return AuthorizationError(
          userMessage: lower.contains('only') || lower.contains('cannot') || lower.contains('not authorized')
              ? msg
              : 'You do not have permission to perform this action.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      if (code == 'PGRST301' || code == '401' || lower.contains('jwt expired')) {
        return AuthenticationError(
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      if (code == 'PGRST116' || code == '404') {
        return ValidationError(
          userMessage: 'The requested record could not be found.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      if (code == '429' || lower.contains('rate limit') || lower.contains('too many requests')) {
        return NetworkError(
          userMessage: 'Too many requests. Please wait a moment and try again.',
          developerMessage: msg,
          code: code.isEmpty ? '429' : code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      if (code == '500' || code == '502' || code == '503') {
        return NetworkError(
          userMessage: 'The server is temporarily unavailable. Please try again shortly.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      if (code == '23505' || code == '409' || code == '40001' || lower.contains('already an active member')) {
        return ConflictError(
          userMessage: lower.contains('already an active member')
              ? 'You are already an active member of this flat.'
              : 'This record already exists or conflicts with another update.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      if (code == '22023' || code == '23514' || lower.contains('must be at least')) {
        return ValidationError(
          userMessage: msg,
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      if (code == 'P0001' || code == 'P0002') {
        return BusinessRuleError(
          userMessage: msg,
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }

      return DatabaseError(
        userMessage: fallbackMessage,
        developerMessage: '$code: $msg',
        code: code.isEmpty ? 'POSTGREST_ERROR' : code,
        cause: error,
        stackTrace: stackTrace,
      );
    }

    AppLogger.error(
      'Unexpected error in $context',
      name: 'SupabaseErrorMapper',
      error: error,
      stackTrace: stackTrace,
    );
    return UnknownError(
      userMessage: fallbackMessage,
      developerMessage: error.toString(),
      cause: error,
      stackTrace: stackTrace,
    );
  }
}
