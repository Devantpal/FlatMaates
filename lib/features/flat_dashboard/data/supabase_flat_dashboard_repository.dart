import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/security/secure_storage_service.dart';
import '../domain/flat_dashboard_models.dart';
import '../domain/flat_dashboard_repository.dart';

/// Supabase-backed implementation of [FlatDashboardRepository] with
/// user-scoped and flat-scoped offline cache fallback.
final class SupabaseFlatDashboardRepository implements FlatDashboardRepository {
  const SupabaseFlatDashboardRepository(this._client, this._secureStorage);

  final sb.SupabaseClient? _client;
  final SecureStorageService _secureStorage;

  static String _cacheKey(String userId, String flatId) =>
      'dash_summary_${userId}_$flatId';

  @override
  Future<Result<FlatDashboardSummary>> getDashboardSummary(
    String flatId,
  ) async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const Failure<FlatDashboardSummary>(
        AuthenticationError(
          userMessage: 'Your session has expired. Please sign in again.',
          developerMessage: 'SupabaseClient or currentUser is null.',
        ),
      );
    }

    try {
      final raw = await client.rpc(
        'get_flat_dashboard_summary',
        params: {'p_flat_id': flatId},
      );
      if (raw is! Map<String, dynamic>) {
        return const Failure<FlatDashboardSummary>(
          DatabaseError(
            userMessage: 'Unable to load dashboard summary.',
            developerMessage: 'Unexpected RPC payload type.',
          ),
        );
      }

      final summary = FlatDashboardSummary.fromJson(raw);
      await _writeCache(userId, flatId, summary);
      return Success<FlatDashboardSummary>(summary);
    } catch (e, st) {
      final failure = SupabaseErrorMapper.map(
        e,
        st,
        context: 'getFlatDashboardSummary',
        fallbackMessage: 'Unable to refresh your flat data.',
      );

      if (failure is NetworkError) {
        final cached = await _readCache(userId, flatId);
        if (cached != null) {
          return Success<FlatDashboardSummary>(
            cached.copyWith(isFromCache: true),
          );
        }
      }
      return Failure<FlatDashboardSummary>(failure);
    }
  }

  Future<void> _writeCache(
    String userId,
    String flatId,
    FlatDashboardSummary summary,
  ) async {
    try {
      await _secureStorage.write(
        key: _cacheKey(userId, flatId),
        value: jsonEncode(summary.toJson()),
      );
    } catch (_) {
      // Cache persistence is best-effort and must not fail the dashboard.
    }
  }

  Future<FlatDashboardSummary?> _readCache(
    String userId,
    String flatId,
  ) async {
    try {
      final raw = await _secureStorage.read(key: _cacheKey(userId, flatId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return FlatDashboardSummary.fromJson(decoded, isFromCache: true);
    } catch (_) {
      return null;
    }
  }
}
