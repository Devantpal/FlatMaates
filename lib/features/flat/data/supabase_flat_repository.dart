import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../../members/domain/membership_models.dart';
import '../domain/flat_models.dart';
import '../domain/flat_repository.dart';

/// Supabase-backed implementation of [FlatRepository] with optional Drift cache.
final class SupabaseFlatRepository implements FlatRepository {
  const SupabaseFlatRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  @override
  Future<Result<List<Flat>>> getMyFlats() async {
    final client = _client;
    if (client == null) {
      return const Failure<List<Flat>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getMyFlats',
        ),
      );
    }

    try {
      final rows = await client
          .from('flats')
          .select('id, name, description, created_by, status, created_at, updated_at')
          .order('created_at', ascending: false);

      final flats = <Flat>[];
      for (final row in rows) {
        final mapped = _mapFlat(row);
        if (mapped.isFailure) {
          return Failure<List<Flat>>(mapped.failureOrNull!);
        }
        flats.add(mapped.valueOrNull!);
      }

      await _cacheFlats(flats);
      return Success<List<Flat>>(flats);
    } catch (e, st) {
      final cached = await _readCachedFlats();
      if (cached.isNotEmpty) {
        return Success<List<Flat>>(cached);
      }
      return Failure<List<Flat>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getMyFlats',
          fallbackMessage: 'Unable to load flats.',
        ),
      );
    }
  }

  @override
  Future<Result<Flat>> getFlatById(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<Flat>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatById',
        ),
      );
    }

    try {
      final row = await client
          .from('flats')
          .select('id, name, description, created_by, status, created_at, updated_at')
          .eq('id', flatId)
          .single();

      return _mapFlat(row);
    } catch (e, st) {
      return Failure<Flat>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatById',
          fallbackMessage: 'Unable to load flat details.',
        ),
      );
    }
  }

  @override
  Future<Result<Flat>> createFlat({
    required String name,
    String? description,
  }) async {
    final nameErr = FlatValidators.validateFlatName(name);
    if (nameErr != null) {
      return Failure<Flat>(
        ValidationError(
          userMessage: nameErr,
          developerMessage: 'Invalid flat name: $name',
        ),
      );
    }

    final client = _client;
    if (client == null) {
      return const Failure<Flat>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in createFlat',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'create_flat',
        params: {
          'p_name': name.trim(),
          'p_description': description?.trim().isEmpty == true
              ? null
              : description?.trim(),
        },
      );
      final map = Map<String, dynamic>.from(res as Map);
      final mapped = _mapFlat(map);
      if (mapped.isSuccess) {
        await _cacheFlats([mapped.valueOrNull!]);
      }
      return mapped;
    } catch (e, st) {
      return Failure<Flat>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createFlat',
          fallbackMessage: 'Unable to create flat.',
        ),
      );
    }
  }

  @override
  Future<Result<CreatedInviteResult>> createInvite({
    required String flatId,
    int expiresInHours = 72,
    int maxUses = 10,
  }) async {
    final paramCheck = FlatValidators.validateInviteParams(
      expiresInHours: expiresInHours,
      maxUses: maxUses,
    );
    if (paramCheck.isFailure) {
      return Failure<CreatedInviteResult>(paramCheck.failureOrNull!);
    }

    final client = _client;
    if (client == null) {
      return const Failure<CreatedInviteResult>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in createInvite',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'create_flat_invite',
        params: {
          'p_flat_id': flatId,
          'p_expires_in_hours': expiresInHours,
          'p_max_uses': maxUses,
        },
      );
      final list = res as List;
      final row = Map<String, dynamic>.from(list.first as Map);
      return Success<CreatedInviteResult>(
        CreatedInviteResult(
          inviteId: row['invite_id'] as String,
          rawCode: row['raw_code'] as String,
          expiresAt: DateTime.parse(row['expires_at'] as String),
          maxUses: (row['max_uses'] as num).toInt(),
        ),
      );
    } catch (e, st) {
      return Failure<CreatedInviteResult>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createInvite',
          fallbackMessage: 'Unable to create invite.',
        ),
      );
    }
  }

  @override
  Future<Result<List<FlatInvite>>> getFlatInvites(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<FlatInvite>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatInvites',
        ),
      );
    }

    try {
      final rows = await client
          .from('flat_invites')
          .select('id, flat_id, created_by, expires_at, max_uses, used_count, status, created_at')
          .eq('flat_id', flatId)
          .order('created_at', ascending: false);

      final invites = <FlatInvite>[];
      for (final row in rows) {
        final statusRes = InviteStatus.fromDbValue(row['status'] as String);
        if (statusRes.isFailure) {
          return Failure<List<FlatInvite>>(statusRes.failureOrNull!);
        }
        invites.add(
          FlatInvite(
            id: row['id'] as String,
            flatId: row['flat_id'] as String,
            createdBy: row['created_by'] as String,
            expiresAt: DateTime.parse(row['expires_at'] as String),
            maxUses: (row['max_uses'] as num).toInt(),
            usedCount: (row['used_count'] as num).toInt(),
            status: statusRes.valueOrNull!,
            createdAt: DateTime.parse(row['created_at'] as String),
          ),
        );
      }
      return Success<List<FlatInvite>>(invites);
    } catch (e, st) {
      return Failure<List<FlatInvite>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatInvites',
          fallbackMessage: 'Unable to load invites.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> revokeInvite(String inviteId) async {
    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in revokeInvite',
        ),
      );
    }

    try {
      await client.rpc('revoke_flat_invite', params: {'p_invite_id': inviteId});
      return const Success<void>(null);
    } catch (e, st) {
      return Failure<void>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'revokeInvite',
          fallbackMessage: 'Unable to revoke invite.',
        ),
      );
    }
  }

  @override
  Future<Result<JoinFlatResult>> joinFlatWithInvite(String rawCode) async {
    final codeErr = FlatValidators.validateInviteCode(rawCode);
    if (codeErr != null) {
      return Failure<JoinFlatResult>(
        ValidationError(
          userMessage: codeErr,
          developerMessage: 'Invalid invite code format',
        ),
      );
    }

    final client = _client;
    if (client == null) {
      return const Failure<JoinFlatResult>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in joinFlatWithInvite',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'join_flat_with_invite',
        params: {'p_raw_code': rawCode.trim().toUpperCase()},
      );
      final list = res as List;
      final row = Map<String, dynamic>.from(list.first as Map);
      final roleRes = FlatRole.fromDbValue(row['role'] as String);
      if (roleRes.isFailure) {
        return Failure<JoinFlatResult>(roleRes.failureOrNull!);
      }
      return Success<JoinFlatResult>(
        JoinFlatResult(
          flatId: row['flat_id'] as String,
          flatName: row['flat_name'] as String,
          memberId: row['member_id'] as String,
          role: roleRes.valueOrNull!,
        ),
      );
    } catch (e, st) {
      return Failure<JoinFlatResult>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'joinFlatWithInvite',
          fallbackMessage: 'Unable to join flat with this invite code.',
        ),
      );
    }
  }

  Result<Flat> _mapFlat(Map<String, dynamic> row) {
    final statusRes = FlatStatus.fromDbValue(row['status'] as String);
    if (statusRes.isFailure) {
      return Failure<Flat>(statusRes.failureOrNull!);
    }
    return Success<Flat>(
      Flat(
        id: row['id'] as String,
        name: row['name'] as String,
        description: row['description'] as String?,
        createdBy: row['created_by'] as String,
        status: statusRes.valueOrNull!,
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
      ),
    );
  }

  Future<void> _cacheFlats(List<Flat> flats) async {
    final db = _db;
    if (db == null || flats.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedFlats,
        flats
            .map(
              (f) => CachedFlatsCompanion.insert(
                id: f.id,
                name: f.name,
                flatDescription: Value(f.description),
                createdBy: f.createdBy,
                status: f.status.dbValue,
                updatedAt: f.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<Flat>> _readCachedFlats() async {
    final db = _db;
    if (db == null) return const [];
    final rows = await db.select(db.cachedFlats).get();
    return rows
        .map(
          (r) => Flat(
            id: r.id,
            name: r.name,
            description: r.flatDescription,
            createdBy: r.createdBy,
            status: FlatStatus.fromDbValue(r.status).valueOrNull ?? FlatStatus.active,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }
}
