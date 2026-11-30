import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/database.dart';
import '../domain/expense_split_models.dart';
import '../domain/expense_splits_repository.dart';

/// Supabase-backed implementation of [ExpenseSplitsRepository] with Drift read cache.
final class SupabaseExpenseSplitsRepository implements ExpenseSplitsRepository {
  const SupabaseExpenseSplitsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, expense_id, flat_id, member_id, amount_paise, created_by, created_at, updated_at';

  @override
  Future<Result<List<ExpenseSplit>>> getSplitsForExpense(String expenseId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<ExpenseSplit>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getSplitsForExpense',
        ),
      );
    }

    try {
      final rows = await client
          .from('expense_splits')
          .select(_selectCols)
          .eq('expense_id', expenseId)
          .order('created_at', ascending: true);

      final splits = rows.map(_mapSplit).toList();
      await _cacheSplits(splits);
      return Success<List<ExpenseSplit>>(splits);
    } catch (e, st) {
      final cached = await _readCachedSplits(expenseId);
      if (cached.isNotEmpty) return Success<List<ExpenseSplit>>(cached);
      return Failure<List<ExpenseSplit>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getSplitsForExpense',
          fallbackMessage: 'Unable to load expense splits.',
        ),
      );
    }
  }

  @override
  Future<Result<List<ExpenseSplit>>> createExpenseSplits({
    required String expenseId,
    required Money expectedExpenseAmount,
    required List<ExpenseSplitAllocation> allocations,
  }) async {
    final check = ExpenseSplitValidators.validateAllocations(
      expectedTotal: expectedExpenseAmount,
      allocations: allocations,
    );
    if (check.isFailure) return Failure<List<ExpenseSplit>>(check.failureOrNull!);

    final client = _client;
    if (client == null) {
      return const Failure<List<ExpenseSplit>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in createExpenseSplits',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'create_expense_splits',
        params: {
          'p_expense_id': expenseId,
          'p_splits': allocations.map((a) => a.toRpcJson()).toList(),
        },
      );
      final rows = (res as List)
          .map((e) => _mapSplit(Map<String, dynamic>.from(e as Map)))
          .toList();
      await _cacheSplits(rows);
      return Success<List<ExpenseSplit>>(rows);
    } catch (e, st) {
      return Failure<List<ExpenseSplit>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createExpenseSplits',
          fallbackMessage: 'Unable to create expense splits.',
        ),
      );
    }
  }

  ExpenseSplit _mapSplit(Map<String, dynamic> row) {
    return ExpenseSplit(
      id: row['id'] as String,
      expenseId: row['expense_id'] as String,
      flatId: row['flat_id'] as String,
      memberId: row['member_id'] as String,
      amount: Money.fromPaise((row['amount_paise'] as num).toInt()),
      createdBy: row['created_by'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }

  Future<void> _cacheSplits(List<ExpenseSplit> splits) async {
    final db = _db;
    if (db == null || splits.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedExpenseSplits,
        splits
            .map(
              (s) => CachedExpenseSplitsCompanion.insert(
                id: s.id,
                expenseId: s.expenseId,
                flatId: s.flatId,
                memberId: s.memberId,
                amountPaise: s.amount.paise,
                createdBy: s.createdBy,
                updatedAt: s.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<ExpenseSplit>> _readCachedSplits(String expenseId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedExpenseSplits)
          ..where((t) => t.expenseId.equals(expenseId)))
        .get();
    return rows
        .map(
          (r) => ExpenseSplit(
            id: r.id,
            expenseId: r.expenseId,
            flatId: r.flatId,
            memberId: r.memberId,
            amount: Money.fromPaise(r.amountPaise),
            createdBy: r.createdBy,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }
}
