import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/presence_models.dart';
import '../domain/presence_repository.dart';

/// Supabase-backed implementation of [PresenceRepository].
final class SupabasePresenceRepository implements PresenceRepository {
  const SupabasePresenceRepository(this._client);

  final sb.SupabaseClient? _client;

  @override
  Future<Result<List<MemberPresenceRecord>>> getFlatPresence(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<MemberPresenceRecord>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatPresence',
        ),
      );
    }

    try {
      final rows = await client
          .from('member_presence')
          .select('id, flat_member_id, status, start_date, end_date, reason, created_at, flat_members!inner(flat_id)')
          .eq('flat_members.flat_id', flatId)
          .order('created_at', ascending: false);

      final records = <MemberPresenceRecord>[];
      for (final row in rows) {
        final mapped = _mapRecord(row);
        if (mapped.isFailure) return Failure<List<MemberPresenceRecord>>(mapped.failureOrNull!);
        records.add(mapped.valueOrNull!);
      }
      return Success<List<MemberPresenceRecord>>(records);
    } catch (e, st) {
      return Failure<List<MemberPresenceRecord>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatPresence',
          fallbackMessage: 'Unable to load member presence.',
        ),
      );
    }
  }

  @override
  Future<Result<MemberPresenceRecord>> setPresence({
    required String flatMemberId,
    required PresenceRange range,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<MemberPresenceRecord>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in setPresence',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'set_member_presence',
        params: {
          'p_flat_member_id': flatMemberId,
          'p_status': range.status.dbValue,
          'p_start_date': _formatDate(range.startDate),
          'p_end_date': range.endDate == null ? null : _formatDate(range.endDate!),
          'p_reason': range.reason,
        },
      );
      return _mapRecord(Map<String, dynamic>.from(res as Map));
    } catch (e, st) {
      return Failure<MemberPresenceRecord>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'setPresence',
          fallbackMessage: 'Unable to update presence.',
        ),
      );
    }
  }

  Result<MemberPresenceRecord> _mapRecord(Map<String, dynamic> row) {
    final statusRes = PresenceStatus.fromDbValue(row['status'] as String);
    if (statusRes.isFailure) {
      return Failure<MemberPresenceRecord>(statusRes.failureOrNull!);
    }
    return Success<MemberPresenceRecord>(
      MemberPresenceRecord(
        id: row['id'] as String,
        flatMemberId: row['flat_member_id'] as String,
        status: statusRes.valueOrNull!,
        startDate: DateTime.parse(row['start_date'] as String),
        endDate: row['end_date'] == null
            ? null
            : DateTime.parse(row['end_date'] as String),
        reason: row['reason'] as String?,
        createdAt: DateTime.parse(row['created_at'] as String),
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
