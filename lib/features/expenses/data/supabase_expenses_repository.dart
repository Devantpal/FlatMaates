import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/database.dart';
import '../domain/expense_draft_models.dart';
import '../domain/expense_models.dart';
import '../domain/expenses_repository.dart';

/// Supabase-backed implementation of [ExpensesRepository] with Drift read cache.
final class SupabaseExpensesRepository implements ExpensesRepository {
  const SupabaseExpensesRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, flat_id, expense_draft_id, payment_event_id, bill_instance_id, created_by, payer_member_id, amount_paise, description, category, occurred_at, created_at, updated_at, status, cancelled_at, cancelled_by, cancellation_reason';

  @override
  Future<Result<List<Expense>>> getFlatExpenses(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<Expense>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatExpenses',
        ),
      );
    }

    try {
      final rows = await client
          .from('expenses')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .order('occurred_at', ascending: false);

      final expenses = <Expense>[];
      for (final row in rows) {
        final mapped = _mapExpense(row);
        if (mapped.isFailure) return Failure<List<Expense>>(mapped.failureOrNull!);
        expenses.add(mapped.valueOrNull!);
      }
      await _cacheExpenses(expenses);
      return Success<List<Expense>>(expenses);
    } catch (e, st) {
      final cached = await _readCachedExpenses(flatId);
      if (cached.isNotEmpty) return Success<List<Expense>>(cached);
      return Failure<List<Expense>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatExpenses',
          fallbackMessage: 'Unable to load official expenses.',
        ),
      );
    }
  }

  @override
  Future<Result<Expense>> createOfficialExpenseFromApprovedDraft({
    required String draftId,
    String? payerMemberId,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<Expense>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage:
              'SupabaseClient is null in createOfficialExpenseFromApprovedDraft',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'create_official_expense_from_approved_draft',
        params: {
          'p_draft_id': draftId,
          'p_payer_member_id': payerMemberId,
        },
      );
      final mapped = _mapExpense(Map<String, dynamic>.from(res as Map));
      if (mapped.isSuccess) await _cacheExpenses([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<Expense>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createOfficialExpenseFromApprovedDraft',
          fallbackMessage: 'Unable to create official expense from draft.',
        ),
      );
    }
  }

  @override
  Future<Result<Expense>> createManualExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  }) async =>
      _postEqualSplitRpc(
        rpcName: 'create_manual_expense_equal_split',
        flatId: flatId,
        amount: amount,
        description: description,
        category: category,
        payerMemberId: payerMemberId,
        splitMemberIds: splitMemberIds,
        occurredAt: occurredAt,
      );

  @override
  Future<Result<Expense>> approveDetectedExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  }) async =>
      _postEqualSplitRpc(
        rpcName: 'approve_detected_expense_equal_split',
        flatId: flatId,
        amount: amount,
        description: description,
        category: category,
        payerMemberId: payerMemberId,
        splitMemberIds: splitMemberIds,
        occurredAt: occurredAt,
      );

  Future<Result<Expense>> _postEqualSplitRpc({
    required String rpcName,
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  }) async {
    final effectiveAt = (occurredAt ?? DateTime.now().toUtc()).toUtc();
    final check = ExpenseValidators.validateCreate(
      amount: amount,
      description: description,
      occurredAt: effectiveAt,
    );
    if (check.isFailure) return Failure<Expense>(check.failureOrNull!);

    if (splitMemberIds.isEmpty) {
      return const Failure<Expense>(
        ValidationError(
          userMessage: 'Select at least one member to split with.',
          developerMessage: 'splitMemberIds is empty',
        ),
      );
    }

    final client = _client;
    if (client == null) {
      return Failure<Expense>(
        AuthenticationError(
          userMessage: 'Please sign in to record an expense.',
          developerMessage: 'SupabaseClient is null in $rpcName',
        ),
      );
    }

    try {
      final res = await client.rpc(
        rpcName,
        params: {
          'p_flat_id': flatId,
          'p_amount_paise': amount.paise,
          'p_description': description.trim(),
          'p_category': category.dbValue,
          'p_payer_member_id': payerMemberId,
          'p_split_member_ids': splitMemberIds,
          'p_occurred_at': effectiveAt.toIso8601String(),
        },
      );
      final mapped = _mapExpense(Map<String, dynamic>.from(res as Map));
      if (mapped.isSuccess) await _cacheExpenses([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<Expense>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: rpcName,
          fallbackMessage: 'Unable to record expense right now.',
        ),
      );
    }
  }

  @override
  Future<Result<Expense>> createOfficialExpense({
    required String flatId,
    String? paymentEventId,
    String? billInstanceId,
    String? payerMemberId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required DateTime occurredAt,
  }) async {
    final check = ExpenseValidators.validateCreate(
      amount: amount,
      description: description,
      occurredAt: occurredAt,
    );
    if (check.isFailure) return Failure<Expense>(check.failureOrNull!);

    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const Failure<Expense>(
        AuthenticationError(
          userMessage: 'Please sign in to create an official expense.',
          developerMessage: 'SupabaseClient or currentUser is null in createOfficialExpense',
        ),
      );
    }

    try {
      final row = await client
          .from('expenses')
          .insert({
            'flat_id': flatId,
            'payment_event_id': ?paymentEventId,
            'bill_instance_id': ?billInstanceId,
            'created_by': userId,
            'payer_member_id': ?payerMemberId,
            'amount_paise': amount.paise,
            'description': description.trim(),
            'category': category.dbValue,
            'occurred_at': occurredAt.toUtc().toIso8601String(),
          })
          .select(_selectCols)
          .single();

      final mapped = _mapExpense(row);
      if (mapped.isSuccess) await _cacheExpenses([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<Expense>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createOfficialExpense',
          fallbackMessage: 'Unable to create official expense.',
        ),
      );
    }
  }

  Result<Expense> _mapExpense(Map<String, dynamic> row) {
    final catRes = ExpenseCategory.fromDbValue(row['category'] as String);
    if (catRes.isFailure) return Failure<Expense>(catRes.failureOrNull!);

    return Success<Expense>(
      Expense(
        id: row['id'] as String,
        flatId: row['flat_id'] as String,
        expenseDraftId: row['expense_draft_id'] as String?,
        paymentEventId: row['payment_event_id'] as String?,
        billInstanceId: row['bill_instance_id'] as String?,
        createdBy: row['created_by'] as String,
        payerMemberId: row['payer_member_id'] as String?,
        amount: Money.fromPaise((row['amount_paise'] as num).toInt()),
        description: row['description'] as String,
        category: catRes.valueOrNull!,
        occurredAt: DateTime.parse(row['occurred_at'] as String),
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
        status: ExpenseStatus.fromDbValue(row['status'] as String?),
        cancelledAt: row['cancelled_at'] == null
            ? null
            : DateTime.parse(row['cancelled_at'] as String),
        cancelledBy: row['cancelled_by'] as String?,
        cancellationReason: row['cancellation_reason'] as String?,
      ),
    );
  }

  @override
  Future<Result<void>> cancelExpense({
    required String expenseId,
    String? reason,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in cancelExpense',
        ),
      );
    }

    try {
      await client.rpc(
        'cancel_expense',
        params: {
          'p_expense_id': expenseId,
          'p_reason': reason?.trim(),
        },
      );
      return const Success<void>(null);
    } catch (e, st) {
      return Failure<void>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'cancelExpense',
          fallbackMessage: 'Unable to cancel expense.',
        ),
      );
    }
  }

  Future<void> _cacheExpenses(List<Expense> expenses) async {
    final db = _db;
    if (db == null || expenses.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedExpenses,
        expenses
            .map(
              (e) => CachedExpensesCompanion.insert(
                id: e.id,
                flatId: e.flatId,
                expenseDraftId: drift.Value(e.expenseDraftId),
                paymentEventId: drift.Value(e.paymentEventId),
                billInstanceId: drift.Value(e.billInstanceId),
                createdBy: e.createdBy,
                payerMemberId: drift.Value(e.payerMemberId),
                amountPaise: e.amount.paise,
                description: e.description,
                category: e.category.dbValue,
                occurredAt: e.occurredAt,
                updatedAt: e.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<Expense>> _readCachedExpenses(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedExpenses)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows
        .map(
          (r) => Expense(
            id: r.id,
            flatId: r.flatId,
            expenseDraftId: r.expenseDraftId,
            paymentEventId: r.paymentEventId,
            billInstanceId: r.billInstanceId,
            createdBy: r.createdBy,
            payerMemberId: r.payerMemberId,
            amount: Money.fromPaise(r.amountPaise),
            description: r.description,
            category: ExpenseCategory.fromDbValue(r.category).valueOrNull ??
                ExpenseCategory.other,
            occurredAt: r.occurredAt,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }
}
