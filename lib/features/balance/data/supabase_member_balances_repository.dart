import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/member_balance.dart';
import 'member_balances_repository.dart';

/// Read-only Supabase implementation of [MemberBalancesRepository] with Drift cache.
final class SupabaseMemberBalancesRepository implements MemberBalancesRepository {
  const SupabaseMemberBalancesRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'flat_id, member_id, credit_paise, debit_paise, balance_paise';

  @override
  Future<Result<List<MemberBalance>>> getBalancesForFlat(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<MemberBalance>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getBalancesForFlat',
        ),
      );
    }

    try {
      final rows = await client
          .from('member_balances')
          .select(_selectCols)
          .eq('flat_id', flatId);

      final balances = rows.map(MemberBalance.fromJson).toList();
      await _replaceFlatCache(flatId, balances);
      return Success<List<MemberBalance>>(balances);
    } catch (e, st) {
      final cached = await _readFlatCache(flatId);
      if (cached.isNotEmpty) return Success<List<MemberBalance>>(cached);
      return Failure<List<MemberBalance>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getBalancesForFlat',
          fallbackMessage: 'Unable to load member balances.',
        ),
      );
    }
  }

  @override
  Future<Result<MemberBalance?>> getBalanceForMember({
    required String flatId,
    required String memberId,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<MemberBalance?>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getBalanceForMember',
        ),
      );
    }

    try {
      final rows = await client
          .from('member_balances')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .eq('member_id', memberId)
          .limit(1);

      if (rows.isEmpty) return const Success<MemberBalance?>(null);
      final balance = MemberBalance.fromJson(rows.first);
      await _upsertSingleCache(balance);
      return Success<MemberBalance?>(balance);
    } catch (e, st) {
      final cached = await _readMemberCache(flatId, memberId);
      if (cached != null) return Success<MemberBalance?>(cached);
      return Failure<MemberBalance?>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getBalanceForMember',
          fallbackMessage: 'Unable to load member balance.',
        ),
      );
    }
  }

  Future<void> _replaceFlatCache(
    String flatId,
    List<MemberBalance> balances,
  ) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().toUtc();
    await db.transaction(() async {
      await (db.delete(db.cachedMemberBalances)
            ..where((t) => t.flatId.equals(flatId)))
          .go();
      if (balances.isEmpty) return;
      await db.batch((batch) {
        batch.insertAll(
          db.cachedMemberBalances,
          balances
              .map(
                (b) => CachedMemberBalancesCompanion.insert(
                  flatId: b.flatId,
                  memberId: b.memberId,
                  creditPaise: b.creditPaise,
                  debitPaise: b.debitPaise,
                  balancePaise: b.balancePaise,
                  cachedAt: now,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<void> _upsertSingleCache(MemberBalance b) async {
    final db = _db;
    if (db == null) return;
    await db.into(db.cachedMemberBalances).insertOnConflictUpdate(
          CachedMemberBalancesCompanion.insert(
            flatId: b.flatId,
            memberId: b.memberId,
            creditPaise: b.creditPaise,
            debitPaise: b.debitPaise,
            balancePaise: b.balancePaise,
            cachedAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<List<MemberBalance>> _readFlatCache(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedMemberBalances)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows
        .map(
          (r) => MemberBalance(
            flatId: r.flatId,
            memberId: r.memberId,
            creditPaise: r.creditPaise,
            debitPaise: r.debitPaise,
            balancePaise: r.balancePaise,
          ),
        )
        .toList();
  }

  Future<MemberBalance?> _readMemberCache(
    String flatId,
    String memberId,
  ) async {
    final db = _db;
    if (db == null) return null;
    final row = await (db.select(db.cachedMemberBalances)
          ..where((t) => t.flatId.equals(flatId))
          ..where((t) => t.memberId.equals(memberId)))
        .getSingleOrNull();
    if (row == null) return null;
    return MemberBalance(
      flatId: row.flatId,
      memberId: row.memberId,
      creditPaise: row.creditPaise,
      debitPaise: row.debitPaise,
      balancePaise: row.balancePaise,
    );
  }
}
