import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/member_outstanding_balance_models.dart';
import 'member_outstanding_balances_repository.dart';

/// Read-only Supabase implementation of [MemberOutstandingBalancesRepository] with Drift cache.
final class SupabaseMemberOutstandingBalancesRepository
    implements MemberOutstandingBalancesRepository {
  const SupabaseMemberOutstandingBalancesRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'flat_id, member_id, ledger_credit_paise, ledger_debit_paise, ledger_balance_paise, settlement_paid_paise, settlement_received_paise, outstanding_balance_paise';

  @override
  Future<Result<List<MemberOutstandingBalance>>> getOutstandingBalancesForFlat(
    String flatId,
  ) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<MemberOutstandingBalance>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage:
              'SupabaseClient is null in getOutstandingBalancesForFlat',
        ),
      );
    }

    try {
      final rows = await client
          .from('member_outstanding_balances')
          .select(_selectCols)
          .eq('flat_id', flatId);

      final items = rows.map(MemberOutstandingBalance.fromJson).toList();
      await _replaceFlatCache(flatId, items);
      return Success<List<MemberOutstandingBalance>>(items);
    } catch (e, st) {
      final cached = await _readFlatCache(flatId);
      if (cached.isNotEmpty) return Success<List<MemberOutstandingBalance>>(cached);
      return Failure<List<MemberOutstandingBalance>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getOutstandingBalancesForFlat',
          fallbackMessage: 'Unable to load outstanding balances.',
        ),
      );
    }
  }

  @override
  Future<Result<MemberOutstandingBalance?>> getOutstandingBalanceForMember({
    required String flatId,
    required String memberId,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<MemberOutstandingBalance?>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage:
              'SupabaseClient is null in getOutstandingBalanceForMember',
        ),
      );
    }

    try {
      final rows = await client
          .from('member_outstanding_balances')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .eq('member_id', memberId)
          .limit(1);

      if (rows.isEmpty) return const Success<MemberOutstandingBalance?>(null);
      final item = MemberOutstandingBalance.fromJson(rows.first);
      await _upsertSingleCache(item);
      return Success<MemberOutstandingBalance?>(item);
    } catch (e, st) {
      final cached = await _readMemberCache(flatId, memberId);
      if (cached != null) return Success<MemberOutstandingBalance?>(cached);
      return Failure<MemberOutstandingBalance?>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getOutstandingBalanceForMember',
          fallbackMessage: 'Unable to load member outstanding balance.',
        ),
      );
    }
  }

  Future<void> _replaceFlatCache(
    String flatId,
    List<MemberOutstandingBalance> items,
  ) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().toUtc();
    await db.transaction(() async {
      await (db.delete(db.cachedMemberOutstandingBalances)
            ..where((t) => t.flatId.equals(flatId)))
          .go();
      if (items.isEmpty) return;
      await db.batch((batch) {
        batch.insertAll(
          db.cachedMemberOutstandingBalances,
          items
              .map(
                (b) => CachedMemberOutstandingBalancesCompanion.insert(
                  flatId: b.flatId,
                  memberId: b.memberId,
                  ledgerCreditPaise: b.ledgerCreditPaise,
                  ledgerDebitPaise: b.ledgerDebitPaise,
                  ledgerBalancePaise: b.ledgerBalancePaise,
                  settlementPaidPaise: b.settlementPaidPaise,
                  settlementReceivedPaise: b.settlementReceivedPaise,
                  outstandingBalancePaise: b.outstandingBalancePaise,
                  cachedAt: now,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<void> _upsertSingleCache(MemberOutstandingBalance b) async {
    final db = _db;
    if (db == null) return;
    await db.into(db.cachedMemberOutstandingBalances).insertOnConflictUpdate(
          CachedMemberOutstandingBalancesCompanion.insert(
            flatId: b.flatId,
            memberId: b.memberId,
            ledgerCreditPaise: b.ledgerCreditPaise,
            ledgerDebitPaise: b.ledgerDebitPaise,
            ledgerBalancePaise: b.ledgerBalancePaise,
            settlementPaidPaise: b.settlementPaidPaise,
            settlementReceivedPaise: b.settlementReceivedPaise,
            outstandingBalancePaise: b.outstandingBalancePaise,
            cachedAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<List<MemberOutstandingBalance>> _readFlatCache(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedMemberOutstandingBalances)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows.map(_mapCached).toList();
  }

  Future<MemberOutstandingBalance?> _readMemberCache(
    String flatId,
    String memberId,
  ) async {
    final db = _db;
    if (db == null) return null;
    final row = await (db.select(db.cachedMemberOutstandingBalances)
          ..where((t) => t.flatId.equals(flatId))
          ..where((t) => t.memberId.equals(memberId)))
        .getSingleOrNull();
    return row == null ? null : _mapCached(row);
  }

  MemberOutstandingBalance _mapCached(CachedMemberOutstandingBalance r) =>
      MemberOutstandingBalance(
        flatId: r.flatId,
        memberId: r.memberId,
        ledgerCreditPaise: r.ledgerCreditPaise,
        ledgerDebitPaise: r.ledgerDebitPaise,
        ledgerBalancePaise: r.ledgerBalancePaise,
        settlementPaidPaise: r.settlementPaidPaise,
        settlementReceivedPaise: r.settlementReceivedPaise,
        outstandingBalancePaise: r.outstandingBalancePaise,
      );
}
