import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/personal_balance.dart';
import '../domain/personal_transaction.dart';
import 'personal_transactions_repository.dart';

final class SupabasePersonalTransactionsRepository
    implements PersonalTransactionsRepository {
  const SupabasePersonalTransactionsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _cols =
      'id, flat_id, from_member_id, to_member_id, amount_paise, description, status, occurred_at, created_by, created_at, updated_at';

  @override
  Future<Result<List<PersonalTransaction>>> getTransactions(
    String flatId,
  ) async {
    final client = _client;
    if (client == null) {
      return _readCached(flatId);
    }
    try {
      final rows = await client
          .from('personal_transactions')
          .select(_cols)
          .eq('flat_id', flatId)
          .order('occurred_at', ascending: false);

      final items = <PersonalTransaction>[];
      for (final raw in rows) {
        final parsed =
            PersonalTransaction.fromJson(Map<String, dynamic>.from(raw));
        if (parsed.isFailure) return Failure(parsed.failureOrNull!);
        items.add(parsed.valueOrNull!);
      }
      await _cache(flatId, items);
      return Success<List<PersonalTransaction>>(items);
    } catch (e, st) {
      final mapped =
          SupabaseErrorMapper.map(e, st, context: 'getPersonalTransactions');
      if (mapped is NetworkError) {
        final cached = await _readCached(flatId);
        if (cached.isSuccess && cached.valueOrNull!.isNotEmpty) {
          return cached;
        }
      }
      return Failure<List<PersonalTransaction>>(mapped);
    }
  }

  @override
  Future<Result<List<PersonalBalance>>> getPersonalBalances(
    String flatId,
  ) async {
    final client = _client;
    if (client == null) {
      return _readCachedBalances(flatId);
    }
    try {
      final rows = await client
          .from('personal_balances')
          .select(
            'flat_id, member_id, money_given_paise, money_received_paise, balance_paise',
          )
          .eq('flat_id', flatId)
          .order('member_id', ascending: true);

      final items = rows
          .map((r) => PersonalBalance.fromJson(Map<String, dynamic>.from(r)))
          .toList(growable: false);
      await _cacheBalances(flatId, items);
      return Success<List<PersonalBalance>>(items);
    } catch (e, st) {
      final mapped =
          SupabaseErrorMapper.map(e, st, context: 'getPersonalBalances');
      if (mapped is NetworkError) {
        final cached = await _readCachedBalances(flatId);
        if (cached.isSuccess && cached.valueOrNull!.isNotEmpty) {
          return cached;
        }
      }
      return Failure<List<PersonalBalance>>(mapped);
    }
  }

  @override
  Future<Result<PersonalTransaction>> createTransaction({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  }) async {
    final validation = PersonalTransactionValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountPaise: amountPaise,
      description: description,
      occurredAt: occurredAt,
    );
    if (validation.isFailure) {
      return Failure<PersonalTransaction>(validation.failureOrNull!);
    }

    final client = _client;
    if (client == null) {
      return const Failure<PersonalTransaction>(
        NetworkError(
          userMessage: 'Recording a personal transaction requires internet.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'create_personal_transaction',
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
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return PersonalTransaction.fromJson(map);
    } catch (e, st) {
      return Failure<PersonalTransaction>(
        SupabaseErrorMapper.map(e, st, context: 'createPersonalTransaction'),
      );
    }
  }

  @override
  Future<Result<PersonalTransaction>> cancelTransaction(
    String transactionId,
  ) async {
    final client = _client;
    if (client == null) {
      return const Failure<PersonalTransaction>(
        NetworkError(
          userMessage: 'Cancelling a personal transaction requires internet.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'cancel_personal_transaction',
        params: {'p_transaction_id': transactionId},
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return PersonalTransaction.fromJson(map);
    } catch (e, st) {
      return Failure<PersonalTransaction>(
        SupabaseErrorMapper.map(e, st, context: 'cancelPersonalTransaction'),
      );
    }
  }

  Future<void> _cache(String flatId, List<PersonalTransaction> items) async {
    final db = _db;
    if (db == null) return;
    await db.transaction(() async {
      await (db.delete(db.cachedPersonalTransactions)
            ..where((t) => t.flatId.equals(flatId)))
          .go();
      for (final tx in items) {
        await db.into(db.cachedPersonalTransactions).insertOnConflictUpdate(
              CachedPersonalTransactionsCompanion.insert(
                id: tx.id,
                flatId: tx.flatId,
                fromMemberId: tx.fromMemberId,
                toMemberId: tx.toMemberId,
                amountPaise: tx.amountPaise,
                description: drift.Value(tx.description),
                status: tx.status.dbValue,
                occurredAt: tx.occurredAt,
                createdBy: tx.createdBy,
                createdAt: tx.createdAt,
                updatedAt: tx.updatedAt,
              ),
            );
      }
    });
  }

  Future<Result<List<PersonalTransaction>>> _readCached(String flatId) async {
    final db = _db;
    if (db == null) {
      return const Success<List<PersonalTransaction>>(<PersonalTransaction>[]);
    }
    final rows = await (db.select(db.cachedPersonalTransactions)
          ..where((t) => t.flatId.equals(flatId))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.occurredAt)]))
        .get();

    final list = <PersonalTransaction>[];
    for (final r in rows) {
      final stRes = PersonalTransactionStatus.fromDbValue(r.status);
      if (stRes.isFailure || r.amountPaise <= 0) continue;
      list.add(
        PersonalTransaction(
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
    return Success<List<PersonalTransaction>>(list);
  }

  Future<void> _cacheBalances(
    String flatId,
    List<PersonalBalance> items,
  ) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().toUtc();
    await db.transaction(() async {
      await (db.delete(db.cachedPersonalBalances)
            ..where((t) => t.flatId.equals(flatId)))
          .go();
      for (final b in items) {
        await db.into(db.cachedPersonalBalances).insertOnConflictUpdate(
              CachedPersonalBalancesCompanion.insert(
                flatId: b.flatId,
                memberId: b.memberId,
                moneyGivenPaise: b.moneyGivenPaise,
                moneyReceivedPaise: b.moneyReceivedPaise,
                balancePaise: b.balancePaise,
                cachedAt: now,
              ),
            );
      }
    });
  }

  Future<Result<List<PersonalBalance>>> _readCachedBalances(
    String flatId,
  ) async {
    final db = _db;
    if (db == null) {
      return const Success<List<PersonalBalance>>(<PersonalBalance>[]);
    }
    final rows = await (db.select(db.cachedPersonalBalances)
          ..where((t) => t.flatId.equals(flatId))
          ..orderBy([(t) => drift.OrderingTerm.asc(t.memberId)]))
        .get();
    return Success<List<PersonalBalance>>(
      rows
          .map(
            (r) => PersonalBalance(
              flatId: r.flatId,
              memberId: r.memberId,
              moneyGivenPaise: r.moneyGivenPaise,
              moneyReceivedPaise: r.moneyReceivedPaise,
              balancePaise: r.balancePaise,
            ),
          )
          .toList(growable: false),
    );
  }
}
