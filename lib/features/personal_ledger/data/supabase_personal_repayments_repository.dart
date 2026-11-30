import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/personal_outstanding.dart';
import '../domain/personal_repayment.dart';
import 'personal_repayments_repository.dart';

/// Supabase-backed implementation of [PersonalRepaymentsRepository].
///
/// All mutations go exclusively through `create_personal_repayment` and
/// `cancel_personal_repayment` SECURITY DEFINER RPCs; direct writes to
/// `public.personal_repayments` are never performed.
final class SupabasePersonalRepaymentsRepository
    implements PersonalRepaymentsRepository {
  const SupabasePersonalRepaymentsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _repaymentCols =
      'id, flat_id, from_member_id, to_member_id, amount_paise, description, status, occurred_at, created_by, created_at, updated_at';

  static const _outstandingCols =
      'flat_id, debtor_member_id, creditor_member_id, outstanding_paise';

  @override
  Future<Result<List<PersonalRepayment>>> getPersonalRepayments(
    String flatId,
  ) async {
    final client = _client;
    if (client == null) {
      return _readCachedRepayments(flatId);
    }
    try {
      final rows = await client
          .from('personal_repayments')
          .select(_repaymentCols)
          .eq('flat_id', flatId)
          .order('occurred_at', ascending: false);

      final items = <PersonalRepayment>[];
      for (final raw in rows) {
        final parsed =
            PersonalRepayment.fromJson(Map<String, dynamic>.from(raw));
        if (parsed.isFailure) return Failure(parsed.failureOrNull!);
        items.add(parsed.valueOrNull!);
      }
      await _cacheRepayments(flatId, items);
      return Success<List<PersonalRepayment>>(items);
    } catch (e, st) {
      final mapped = mapError(e, st, context: 'getPersonalRepayments');
      if (mapped is NetworkError) {
        final cached = await _readCachedRepayments(flatId);
        if (cached.isSuccess && cached.valueOrNull!.isNotEmpty) {
          return cached;
        }
      }
      return Failure<List<PersonalRepayment>>(mapped);
    }
  }

  @override
  Future<Result<List<PersonalOutstanding>>> getPersonalOutstandingBalances(
    String flatId,
  ) async {
    final client = _client;
    if (client == null) {
      return _readCachedOutstanding(flatId);
    }
    try {
      final rows = await client
          .from('personal_outstanding_balances')
          .select(_outstandingCols)
          .eq('flat_id', flatId)
          .order('outstanding_paise', ascending: false);

      final items = <PersonalOutstanding>[];
      for (final raw in rows) {
        final parsed =
            PersonalOutstanding.fromJson(Map<String, dynamic>.from(raw));
        if (parsed.isFailure) return Failure(parsed.failureOrNull!);
        items.add(parsed.valueOrNull!);
      }
      await _cacheOutstanding(flatId, items);
      return Success<List<PersonalOutstanding>>(items);
    } catch (e, st) {
      final mapped = mapError(e, st, context: 'getPersonalOutstandingBalances');
      if (mapped is NetworkError) {
        final cached = await _readCachedOutstanding(flatId);
        if (cached.isSuccess && cached.valueOrNull!.isNotEmpty) {
          return cached;
        }
      }
      return Failure<List<PersonalOutstanding>>(mapped);
    }
  }

  @override
  Future<Result<PersonalRepayment>> createPersonalRepayment({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  }) async {
    final validation = PersonalRepaymentValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      occurredAt: occurredAt,
    );
    if (validation.isFailure) {
      return Failure<PersonalRepayment>(validation.failureOrNull!);
    }

    final client = _client;
    if (client == null) {
      return const Failure<PersonalRepayment>(
        NetworkError(
          userMessage: 'Recording a personal repayment requires internet.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final rawId = await client.rpc(
        'create_personal_repayment',
        params: {
          'p_flat_id': flatId,
          'p_from_member_id': fromMemberId,
          'p_to_member_id': toMemberId,
          'p_amount_paise': amountPaise,
          'p_description': description?.trim(),
          if (occurredAt != null)
            'p_occurred_at': occurredAt.toUtc().toIso8601String(),
        },
      );
      final createdId = rawId is String ? rawId : rawId.toString();
      final row = await client
          .from('personal_repayments')
          .select(_repaymentCols)
          .eq('id', createdId)
          .single();
      final parsed = PersonalRepayment.fromJson(Map<String, dynamic>.from(row));
      if (parsed.isSuccess) {
        await _upsertCachedRepayment(parsed.valueOrNull!);
      }
      return parsed;
    } catch (e, st) {
      return Failure<PersonalRepayment>(
        mapError(e, st, context: 'createPersonalRepayment'),
      );
    }
  }

  @override
  Future<Result<PersonalRepayment>> cancelPersonalRepayment(
    String repaymentId,
  ) async {
    final client = _client;
    if (client == null) {
      return const Failure<PersonalRepayment>(
        NetworkError(
          userMessage: 'Cancelling a personal repayment requires internet.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'cancel_personal_repayment',
        params: {'p_repayment_id': repaymentId},
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      final parsed = PersonalRepayment.fromJson(map);
      if (parsed.isSuccess) {
        await _upsertCachedRepayment(parsed.valueOrNull!);
      }
      return parsed;
    } catch (e, st) {
      return Failure<PersonalRepayment>(
        mapError(e, st, context: 'cancelPersonalRepayment'),
      );
    }
  }

  /// Maps PostgreSQL/PostgREST/network errors into safe application-level
  /// [AppFailure]s without exposing raw SQL error text.
  static AppFailure mapError(
    Object error,
    StackTrace stackTrace, {
    required String context,
  }) {
    if (error is SocketException) {
      return NetworkError(
        developerMessage: error.message,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (error is sb.PostgrestException) {
      final msg = error.message;
      final lower = msg.toLowerCase();
      final code = error.code ?? '';

      if (lower.contains('authentication required')) {
        return AuthenticationError(
          userMessage: 'Please sign in to continue.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('exceeds outstanding balance')) {
        return BusinessRuleError(
          userMessage:
              'Repayment exceeds the current outstanding amount. Refresh the balance and try again.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('no outstanding personal balance owed')) {
        return BusinessRuleError(
          userMessage: 'No outstanding personal balance is owed to this member.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('personal repayment not found')) {
        return BusinessRuleError(
          userMessage: 'This personal repayment could not be found.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('only recorded personal repayments can be cancelled')) {
        return BusinessRuleError(
          userMessage: 'This personal repayment has already been cancelled.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('only owner, admin, or the creator can cancel')) {
        return AuthorizationError(
          userMessage:
              'Only a flat admin or the member who recorded this repayment can cancel it.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('members can only record personal repayments involving themselves')) {
        return AuthorizationError(
          userMessage:
              'You can only record personal repayments involving yourself.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('active flat membership required')) {
        return AuthorizationError(
          userMessage: 'You are not an active member of this flat.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('payer must be an active member') ||
          lower.contains('receiver must be an active member')) {
        return ValidationError(
          userMessage: 'Both members must be active members of this flat.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('payer and receiver must be different')) {
        return ValidationError(
          userMessage: 'You cannot record a repayment to yourself.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('amount must be positive')) {
        return ValidationError(
          userMessage: 'Repayment amount must be greater than zero.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      if (lower.contains('occurred_at cannot be in the future')) {
        return ValidationError(
          userMessage: 'Repayment date cannot be in the future.',
          developerMessage: msg,
          code: code,
          cause: error,
          stackTrace: stackTrace,
        );
      }
      return DatabaseError(
        userMessage: 'Could not process personal repayment. Please try again.',
        developerMessage: '$code: $msg',
        code: code.isEmpty ? 'POSTGREST_ERROR' : code,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    return SupabaseErrorMapper.map(
      error,
      stackTrace,
      context: context,
      fallbackMessage: 'Could not process personal repayment. Please try again.',
    );
  }

  Future<void> _upsertCachedRepayment(PersonalRepayment rep) async {
    final db = _db;
    if (db == null) return;
    await db.into(db.cachedPersonalRepayments).insertOnConflictUpdate(
          CachedPersonalRepaymentsCompanion.insert(
            id: rep.id,
            flatId: rep.flatId,
            fromMemberId: rep.fromMemberId,
            toMemberId: rep.toMemberId,
            amountPaise: rep.amountPaise,
            description: drift.Value(rep.description),
            status: rep.status.dbValue,
            occurredAt: rep.occurredAt,
            createdBy: rep.createdBy,
            createdAt: rep.createdAt,
            updatedAt: rep.updatedAt,
          ),
        );
  }

  Future<void> _cacheRepayments(
    String flatId,
    List<PersonalRepayment> items,
  ) async {
    final db = _db;
    if (db == null) return;
    await db.transaction(() async {
      await (db.delete(db.cachedPersonalRepayments)
            ..where((t) => t.flatId.equals(flatId)))
          .go();
      for (final rep in items) {
        await _upsertCachedRepayment(rep);
      }
    });
  }

  Future<Result<List<PersonalRepayment>>> _readCachedRepayments(
    String flatId,
  ) async {
    final db = _db;
    if (db == null) {
      return const Success<List<PersonalRepayment>>(<PersonalRepayment>[]);
    }
    final rows = await (db.select(db.cachedPersonalRepayments)
          ..where((t) => t.flatId.equals(flatId))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.occurredAt)]))
        .get();

    final list = <PersonalRepayment>[];
    for (final r in rows) {
      final stRes = PersonalRepaymentStatus.fromDbValue(r.status);
      if (stRes.isFailure || r.amountPaise <= 0) continue;
      list.add(
        PersonalRepayment(
          id: r.id,
          flatId: r.flatId,
          fromMemberId: r.fromMemberId,
          toMemberId: r.toMemberId,
          amountPaise: r.amountPaise,
          description: r.description,
          status: stRes.valueOrNull!,
          occurredAt: r.occurredAt,
          createdBy: r.createdBy,
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
        ),
      );
    }
    return Success<List<PersonalRepayment>>(list);
  }

  Future<void> _cacheOutstanding(
    String flatId,
    List<PersonalOutstanding> items,
  ) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().toUtc();
    await db.transaction(() async {
      await (db.delete(db.cachedPersonalOutstandingBalances)
            ..where((t) => t.flatId.equals(flatId)))
          .go();
      for (final item in items) {
        await db
            .into(db.cachedPersonalOutstandingBalances)
            .insertOnConflictUpdate(
              CachedPersonalOutstandingBalancesCompanion.insert(
                flatId: item.flatId,
                debtorMemberId: item.debtorMemberId,
                creditorMemberId: item.creditorMemberId,
                outstandingPaise: item.outstandingPaise,
                cachedAt: now,
              ),
            );
      }
    });
  }

  Future<Result<List<PersonalOutstanding>>> _readCachedOutstanding(
    String flatId,
  ) async {
    final db = _db;
    if (db == null) {
      return const Success<List<PersonalOutstanding>>(
        <PersonalOutstanding>[],
      );
    }
    final rows = await (db.select(db.cachedPersonalOutstandingBalances)
          ..where((t) => t.flatId.equals(flatId))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.outstandingPaise)]))
        .get();
    return Success<List<PersonalOutstanding>>(
      rows
          .where((r) => r.outstandingPaise > 0)
          .map(
            (r) => PersonalOutstanding(
              flatId: r.flatId,
              debtorMemberId: r.debtorMemberId,
              creditorMemberId: r.creditorMemberId,
              outstandingPaise: r.outstandingPaise,
            ),
          )
          .toList(growable: false),
    );
  }
}
