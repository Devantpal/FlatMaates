import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/database.dart';
import '../domain/recurring_bill_models.dart';
import '../domain/recurring_bills_repository.dart';

/// Supabase-backed implementation of [RecurringBillsRepository] with Drift read cache.
final class SupabaseRecurringBillsRepository implements RecurringBillsRepository {
  const SupabaseRecurringBillsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, flat_id, name, category, expected_amount_paise, frequency, due_day, reminder_days_before, active, created_by, created_at, updated_at';

  @override
  Future<Result<List<RecurringBill>>> getFlatBills(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<RecurringBill>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatBills',
        ),
      );
    }

    try {
      final rows = await client
          .from('recurring_bills')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .order('due_day', ascending: true);

      final bills = <RecurringBill>[];
      for (final row in rows) {
        final mapped = _mapBill(row);
        if (mapped.isFailure) {
          return Failure<List<RecurringBill>>(mapped.failureOrNull!);
        }
        bills.add(mapped.valueOrNull!);
      }

      await _cacheBills(bills);
      return Success<List<RecurringBill>>(bills);
    } catch (e, st) {
      final cached = await _readCachedBills(flatId);
      if (cached.isNotEmpty) {
        return Success<List<RecurringBill>>(cached);
      }
      return Failure<List<RecurringBill>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatBills',
          fallbackMessage: 'Unable to load recurring bills.',
        ),
      );
    }
  }

  @override
  Future<Result<RecurringBill>> createBill({
    required String flatId,
    required String name,
    required BillCategory category,
    required Money expectedAmount,
    BillFrequency frequency = BillFrequency.monthly,
    required int dueDay,
    int reminderDaysBefore = 3,
  }) async {
    final check = RecurringBillValidators.validateInput(
      name: name,
      expectedAmount: expectedAmount,
      dueDay: dueDay,
    );
    if (check.isFailure) return Failure<RecurringBill>(check.failureOrNull!);

    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const Failure<RecurringBill>(
        AuthenticationError(
          userMessage: 'Please sign in to create a recurring bill.',
          developerMessage: 'SupabaseClient or currentUser is null in createBill',
        ),
      );
    }

    try {
      final row = await client
          .from('recurring_bills')
          .insert({
            'flat_id': flatId,
            'name': name.trim(),
            'category': category.dbValue,
            'expected_amount_paise': expectedAmount.paise,
            'frequency': frequency.dbValue,
            'due_day': dueDay,
            'reminder_days_before': reminderDaysBefore,
            'active': true,
            'created_by': userId,
          })
          .select(_selectCols)
          .single();

      final mapped = _mapBill(row);
      if (mapped.isSuccess) await _cacheBills([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<RecurringBill>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createBill',
          fallbackMessage: 'Unable to create recurring bill.',
        ),
      );
    }
  }

  @override
  Future<Result<RecurringBill>> updateBill({
    required String billId,
    String? name,
    BillCategory? category,
    Money? expectedAmount,
    BillFrequency? frequency,
    int? dueDay,
    int? reminderDaysBefore,
    bool? active,
  }) async {
    if (name != null && (name.trim().length < 2 || name.trim().length > 100)) {
      return const Failure<RecurringBill>(
        ValidationError(
          userMessage: 'Bill name must be between 2 and 100 characters.',
          developerMessage: 'Invalid recurring bill name on update',
        ),
      );
    }
    if (expectedAmount != null && !expectedAmount.isPositive) {
      return const Failure<RecurringBill>(
        ValidationError(
          userMessage: 'Expected amount must be greater than zero.',
          developerMessage: 'Invalid expectedAmount on update',
        ),
      );
    }
    if (dueDay != null && (dueDay < 1 || dueDay > 31)) {
      return const Failure<RecurringBill>(
        ValidationError(
          userMessage: 'Due day must be between 1 and 31.',
          developerMessage: 'Invalid dueDay on update',
        ),
      );
    }

    final client = _client;
    if (client == null) {
      return const Failure<RecurringBill>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in updateBill',
        ),
      );
    }

    final payload = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      'category': ?category?.dbValue,
      'expected_amount_paise': ?expectedAmount?.paise,
      'frequency': ?frequency?.dbValue,
      'due_day': ?dueDay,
      'active': ?active,
    };

    try {
      final row = await client
          .from('recurring_bills')
          .update(payload)
          .eq('id', billId)
          .select(_selectCols)
          .single();

      final mapped = _mapBill(row);
      if (mapped.isSuccess) await _cacheBills([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<RecurringBill>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'updateBill',
          fallbackMessage: 'Unable to update recurring bill.',
        ),
      );
    }
  }

  @override
  Future<Result<RecurringBill>> setBillActive({
    required String billId,
    required bool active,
  }) {
    return updateBill(billId: billId, active: active);
  }

  Result<RecurringBill> _mapBill(Map<String, dynamic> row) {
    final catRes = BillCategory.fromDbValue(row['category'] as String);
    if (catRes.isFailure) return Failure<RecurringBill>(catRes.failureOrNull!);

    final freqRes = BillFrequency.fromDbValue(row['frequency'] as String);
    if (freqRes.isFailure) return Failure<RecurringBill>(freqRes.failureOrNull!);

    return Success<RecurringBill>(
      RecurringBill(
        id: row['id'] as String,
        flatId: row['flat_id'] as String,
        name: row['name'] as String,
        category: catRes.valueOrNull!,
        expectedAmount: Money.fromPaise((row['expected_amount_paise'] as num).toInt()),
        frequency: freqRes.valueOrNull!,
        dueDay: (row['due_day'] as num).toInt(),
        reminderDaysBefore: (row['reminder_days_before'] as num?)?.toInt() ?? 3,
        active: row['active'] as bool,
        createdBy: row['created_by'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
      ),
    );
  }

  Future<void> _cacheBills(List<RecurringBill> bills) async {
    final db = _db;
    if (db == null || bills.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedRecurringBills,
        bills
            .map(
              (b) => CachedRecurringBillsCompanion.insert(
                id: b.id,
                flatId: b.flatId,
                name: b.name,
                category: b.category.dbValue,
                expectedAmountPaise: b.expectedAmount.paise,
                frequency: b.frequency.dbValue,
                dueDay: b.dueDay,
                active: b.active,
                createdBy: b.createdBy,
                updatedAt: b.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<RecurringBill>> _readCachedBills(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedRecurringBills)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows
        .map(
          (r) => RecurringBill(
            id: r.id,
            flatId: r.flatId,
            name: r.name,
            category: BillCategory.fromDbValue(r.category).valueOrNull ??
                BillCategory.other,
            expectedAmount: Money.fromPaise(r.expectedAmountPaise),
            frequency: BillFrequency.fromDbValue(r.frequency).valueOrNull ??
                BillFrequency.monthly,
            dueDay: r.dueDay,
            active: r.active,
            createdBy: r.createdBy,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }
}
