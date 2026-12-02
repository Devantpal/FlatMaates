import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/members_repository.dart';
import '../domain/membership_models.dart';

/// Supabase-backed implementation of [MembersRepository].
///
/// Reads co-member profiles strictly from `flat_member_profiles` (never `public.users` email/phone).
final class SupabaseMembersRepository implements MembersRepository {
  const SupabaseMembersRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  @override
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<FlatMember>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatMembers',
        ),
      );
    }

    try {
      final memberRows = await client
          .from('flat_members')
          .select('id, flat_id, user_id, role, status, joined_at, left_at')
          .eq('flat_id', flatId)
          .order('joined_at', ascending: true);

      final userIds = memberRows
          .map((r) => r['user_id'] as String)
          .toSet()
          .toList();

      final profileMap = <String, Map<String, dynamic>>{};
      if (userIds.isNotEmpty) {
        final profileRows = await client
            .from('flat_member_profiles')
            .select('id, full_name, avatar_url, upi_id')
            .inFilter('id', userIds);
        for (final p in profileRows) {
          profileMap[p['id'] as String] = p;
        }
      }

      final members = <FlatMember>[];
      for (final row in memberRows) {
        final roleRes = FlatRole.fromDbValue(row['role'] as String);
        final statusRes = MembershipStatus.fromDbValue(row['status'] as String);
        if (roleRes.isFailure) return Failure<List<FlatMember>>(roleRes.failureOrNull!);
        if (statusRes.isFailure) return Failure<List<FlatMember>>(statusRes.failureOrNull!);

        final userId = row['user_id'] as String;
        final profile = profileMap[userId];
        members.add(
          FlatMember(
            id: row['id'] as String,
            flatId: row['flat_id'] as String,
            userId: userId,
            role: roleRes.valueOrNull!,
            status: statusRes.valueOrNull!,
            joinedAt: DateTime.parse(row['joined_at'] as String),
            leftAt: row['left_at'] == null
                ? null
                : DateTime.parse(row['left_at'] as String),
            fullName: (profile?['full_name'] as String?) ?? 'FlatMaates Member',
            avatarUrl: profile?['avatar_url'] as String?,
            upiId: profile?['upi_id'] as String?,
          ),
        );
      }

      await _cacheMembers(members);
      return Success<List<FlatMember>>(members);
    } catch (e, st) {
      final cached = await _readCachedMembers(flatId);
      if (cached.isNotEmpty) {
        return Success<List<FlatMember>>(cached);
      }
      return Failure<List<FlatMember>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatMembers',
          fallbackMessage: 'Unable to load flat members.',
        ),
      );
    }
  }

  @override
  Future<Result<FlatMember>> changeMemberRole({
    required String memberId,
    required FlatRole newRole,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<FlatMember>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in changeMemberRole',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'change_member_role',
        params: {'p_member_id': memberId, 'p_new_role': newRole.dbValue},
      );
      final row = Map<String, dynamic>.from(res as Map);
      final roleRes = FlatRole.fromDbValue(row['role'] as String);
      final statusRes = MembershipStatus.fromDbValue(row['status'] as String);
      if (roleRes.isFailure) return Failure<FlatMember>(roleRes.failureOrNull!);
      if (statusRes.isFailure) return Failure<FlatMember>(statusRes.failureOrNull!);

      return Success<FlatMember>(
        FlatMember(
          id: row['id'] as String,
          flatId: row['flat_id'] as String,
          userId: row['user_id'] as String,
          role: roleRes.valueOrNull!,
          status: statusRes.valueOrNull!,
          joinedAt: DateTime.parse(row['joined_at'] as String),
          leftAt: row['left_at'] == null
              ? null
              : DateTime.parse(row['left_at'] as String),
          fullName: 'Member',
        ),
      );
    } catch (e, st) {
      return Failure<FlatMember>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'changeMemberRole',
          fallbackMessage: 'Unable to update member role.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> transferOwnership({
    required String flatId,
    required String targetMemberId,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in transferOwnership',
        ),
      );
    }

    try {
      await client.rpc(
        'transfer_flat_ownership',
        params: {'p_flat_id': flatId, 'p_target_member_id': targetMemberId},
      );
      return const Success<void>(null);
    } catch (e, st) {
      return Failure<void>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'transferOwnership',
          fallbackMessage: 'Unable to transfer ownership.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> leaveFlat(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in leaveFlat',
        ),
      );
    }

    try {
      await client.rpc('leave_flat', params: {'p_flat_id': flatId});
      return const Success<void>(null);
    } catch (e, st) {
      return Failure<void>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'leaveFlat',
          fallbackMessage: 'Unable to leave flat.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> removeMember(String memberId, {String? reason}) async {
    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in removeMember',
        ),
      );
    }

    try {
      final cleanReason = reason?.trim();
      if (cleanReason != null && cleanReason.isNotEmpty) {
        await client.rpc(
          'remove_member_with_reason',
          params: {'p_member_id': memberId, 'p_reason': cleanReason},
        );
      } else {
        await client.rpc('remove_member', params: {'p_member_id': memberId});
      }
      return const Success<void>(null);
    } catch (e, st) {
      return Failure<void>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'removeMember',
          fallbackMessage: 'Unable to remove member.',
        ),
      );
    }
  }

  Future<void> _cacheMembers(List<FlatMember> members) async {
    final db = _db;
    if (db == null || members.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedFlatMembers,
        members
            .map(
              (m) => CachedFlatMembersCompanion.insert(
                id: m.id,
                flatId: m.flatId,
                userId: m.userId,
                role: m.role.dbValue,
                status: m.status.dbValue,
                fullName: m.fullName,
                avatarUrl: Value(m.avatarUrl),
                upiId: Value(m.upiId),
                joinedAt: m.joinedAt,
                leftAt: Value(m.leftAt),
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<FlatMember>> _readCachedMembers(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedFlatMembers)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows
        .map(
          (r) => FlatMember(
            id: r.id,
            flatId: r.flatId,
            userId: r.userId,
            role: FlatRole.fromDbValue(r.role).valueOrNull ?? FlatRole.member,
            status: MembershipStatus.fromDbValue(r.status).valueOrNull ??
                MembershipStatus.active,
            joinedAt: r.joinedAt,
            leftAt: r.leftAt,
            fullName: r.fullName,
            avatarUrl: r.avatarUrl,
            upiId: r.upiId,
          ),
        )
        .toList();
  }
}
