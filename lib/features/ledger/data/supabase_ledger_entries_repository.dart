import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/ledger_entry.dart';
import 'ledger_entries_repository.dart';

/// Supabase-backed implementation of [LedgerEntriesRepository] with Drift read cache.
final class SupabaseLedgerEntriesRepository implements LedgerEntriesRepository {
  const SupabaseLedgerEntriesRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by, created_at, updated_at';

  @override
  Future<Result<List<LedgerEntry>>> getLedgerEntriesForExpense(
    String expenseId,
  ) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<LedgerEntry>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getLedgerEntriesForExpense',
        ),
      );
    }

    try {
      final rows = await client
          .from('ledger_entries')
          .select(_selectCols)
          .eq('expense_id', expenseId)
          .order('entry_type', ascending: true);

      final entries = <LedgerEntry>[];
      for (final row in rows) {
        final mapped = _mapEntry(row);
        if (mapped.isFailure) return Failure<List<LedgerEntry>>(mapped.failureOrNull!);
        entries.add(mapped.valueOrNull!);
      }
      await _cacheEntries(entries);
      return Success<List<LedgerEntry>>(entries);
    } catch (e, st) {
      final cached = await _readCachedByExpense(expenseId);
      if (cached.isNotEmpty) return Success<List<LedgerEntry>>(cached);
      return Failure<List<LedgerEntry>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getLedgerEntriesForExpense',
          fallbackMessage: 'Unable to load ledger entries.',
        ),
      );
    }
  }

  @override
  Future<Result<List<LedgerEntry>>> getLedgerEntriesForFlat(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<LedgerEntry>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getLedgerEntriesForFlat',
        ),
      );
    }

    try {
      final rows = await client
          .from('ledger_entries')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .order('created_at', ascending: false);

      final entries = <LedgerEntry>[];
      for (final row in rows) {
        final mapped = _mapEntry(row);
        if (mapped.isFailure) return Failure<List<LedgerEntry>>(mapped.failureOrNull!);
        entries.add(mapped.valueOrNull!);
      }
      await _cacheEntries(entries);
      return Success<List<LedgerEntry>>(entries);
    } catch (e, st) {
      final cached = await _readCachedByFlat(flatId);
      if (cached.isNotEmpty) return Success<List<LedgerEntry>>(cached);
      return Failure<List<LedgerEntry>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getLedgerEntriesForFlat',
          fallbackMessage: 'Unable to load flat ledger entries.',
        ),
      );
    }
  }

  @override
  Future<Result<List<LedgerEntry>>> createLedgerEntriesFromExpense(
    String expenseId,
  ) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<LedgerEntry>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage:
              'SupabaseClient is null in createLedgerEntriesFromExpense',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'create_ledger_entries_from_expense',
        params: {'p_expense_id': expenseId},
      );
      final entries = <LedgerEntry>[];
      for (final raw in (res as List)) {
        final mapped = _mapEntry(Map<String, dynamic>.from(raw as Map));
        if (mapped.isFailure) return Failure<List<LedgerEntry>>(mapped.failureOrNull!);
        entries.add(mapped.valueOrNull!);
      }
      await _cacheEntries(entries);
      return Success<List<LedgerEntry>>(entries);
    } catch (e, st) {
      return Failure<List<LedgerEntry>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createLedgerEntriesFromExpense',
          fallbackMessage: 'Unable to generate ledger entries.',
        ),
      );
    }
  }

  Result<LedgerEntry> _mapEntry(Map<String, dynamic> row) {
    final typeRes = LedgerEntryType.fromDbValue(row['entry_type'] as String);
    if (typeRes.isFailure) return Failure<LedgerEntry>(typeRes.failureOrNull!);

    return Success<LedgerEntry>(
      LedgerEntry(
        id: row['id'] as String,
        flatId: row['flat_id'] as String,
        expenseId: row['expense_id'] as String,
        memberId: row['member_id'] as String,
        entryType: typeRes.valueOrNull!,
        amountPaise: (row['amount_paise'] as num).toInt(),
        sourceSplitId: row['source_split_id'] as String?,
        createdBy: row['created_by'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
      ),
    );
  }

  Future<void> _cacheEntries(List<LedgerEntry> entries) async {
    final db = _db;
    if (db == null || entries.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedLedgerEntries,
        entries
            .map(
              (e) => CachedLedgerEntriesCompanion.insert(
                id: e.id,
                flatId: e.flatId,
                expenseId: e.expenseId,
                memberId: e.memberId,
                entryType: e.entryType.dbValue,
                amountPaise: e.amountPaise,
                sourceSplitId: drift.Value(e.sourceSplitId),
                createdBy: e.createdBy,
                createdAt: e.createdAt,
                updatedAt: e.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<LedgerEntry>> _readCachedByExpense(String expenseId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedLedgerEntries)
          ..where((t) => t.expenseId.equals(expenseId)))
        .get();
    return rows.map(_mapCached).toList();
  }

  Future<List<LedgerEntry>> _readCachedByFlat(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedLedgerEntries)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows.map(_mapCached).toList();
  }

  LedgerEntry _mapCached(CachedLedgerEntry r) => LedgerEntry(
        id: r.id,
        flatId: r.flatId,
        expenseId: r.expenseId,
        memberId: r.memberId,
        entryType:
            LedgerEntryType.fromDbValue(r.entryType).valueOrNull ??
                LedgerEntryType.debit,
        amountPaise: r.amountPaise,
        sourceSplitId: r.sourceSplitId,
        createdBy: r.createdBy,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
      );
}
