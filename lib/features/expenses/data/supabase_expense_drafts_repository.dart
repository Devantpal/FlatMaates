import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/database.dart';
import '../domain/expense_draft_models.dart';
import '../domain/expense_drafts_repository.dart';

/// Supabase-backed implementation of [ExpenseDraftsRepository] with Drift read cache.
final class SupabaseExpenseDraftsRepository implements ExpenseDraftsRepository {
  const SupabaseExpenseDraftsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, flat_id, payment_event_id, bill_instance_id, created_by, payer_member_id, amount_paise, description, category, draft_source, status, occurred_at, created_at, updated_at';

  @override
  Future<Result<List<ExpenseDraft>>> getFlatDrafts(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<ExpenseDraft>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatDrafts',
        ),
      );
    }

    try {
      final rows = await client
          .from('expense_drafts')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .order('occurred_at', ascending: false);

      final drafts = <ExpenseDraft>[];
      for (final row in rows) {
        final mapped = _mapDraft(row);
        if (mapped.isFailure) return Failure<List<ExpenseDraft>>(mapped.failureOrNull!);
        drafts.add(mapped.valueOrNull!);
      }
      await _cacheDrafts(drafts);
      return Success<List<ExpenseDraft>>(drafts);
    } catch (e, st) {
      final cached = await _readCachedDrafts(flatId);
      if (cached.isNotEmpty) return Success<List<ExpenseDraft>>(cached);
      return Failure<List<ExpenseDraft>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatDrafts',
          fallbackMessage: 'Unable to load expense drafts.',
        ),
      );
    }
  }

  @override
  Future<Result<ExpenseDraft>> getDraftById(String draftId) async {
    final client = _client;
    if (client == null) {
      return const Failure<ExpenseDraft>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getDraftById',
        ),
      );
    }

    try {
      final row = await client
          .from('expense_drafts')
          .select(_selectCols)
          .eq('id', draftId)
          .single();
      return _mapDraft(row);
    } catch (e, st) {
      return Failure<ExpenseDraft>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getDraftById',
          fallbackMessage: 'Unable to load expense draft.',
        ),
      );
    }
  }

  @override
  Future<Result<ExpenseDraft>> createDraft({
    required String flatId,
    String? paymentEventId,
    String? billInstanceId,
    String? payerMemberId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required ExpenseDraftSource draftSource,
    required DateTime occurredAt,
    ExpenseDraftStatus status = ExpenseDraftStatus.draft,
  }) async {
    final check = ExpenseDraftValidators.validateCreate(
      amount: amount,
      description: description,
      draftSource: draftSource,
      occurredAt: occurredAt,
      paymentEventId: paymentEventId,
      billInstanceId: billInstanceId,
    );
    if (check.isFailure) return Failure<ExpenseDraft>(check.failureOrNull!);

    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const Failure<ExpenseDraft>(
        AuthenticationError(
          userMessage: 'Please sign in to create an expense draft.',
          developerMessage: 'SupabaseClient or currentUser is null in createDraft',
        ),
      );
    }

    try {
      final row = await client
          .from('expense_drafts')
          .insert({
            'flat_id': flatId,
            'payment_event_id': ?paymentEventId,
            'bill_instance_id': ?billInstanceId,
            'created_by': userId,
            'payer_member_id': ?payerMemberId,
            'amount_paise': amount.paise,
            'description': description.trim(),
            'category': category.dbValue,
            'draft_source': draftSource.dbValue,
            'status': status.dbValue,
            'occurred_at': occurredAt.toUtc().toIso8601String(),
          })
          .select(_selectCols)
          .single();

      final mapped = _mapDraft(row);
      if (mapped.isSuccess) await _cacheDrafts([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<ExpenseDraft>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createDraft',
          fallbackMessage: 'Unable to create expense draft.',
        ),
      );
    }
  }

  @override
  Future<Result<ExpenseDraft>> editDraft({
    required String draftId,
    Money? amount,
    String? description,
    ExpenseCategory? category,
    String? payerMemberId,
    DateTime? occurredAt,
  }) {
    if (amount != null && !amount.isPositive) {
      return Future.value(
        const Failure<ExpenseDraft>(
          ValidationError(
            userMessage: 'Amount must be greater than zero.',
            developerMessage: 'Invalid amount on editDraft',
          ),
        ),
      );
    }
    if (description != null &&
        (description.trim().length < 2 || description.length > 240)) {
      return Future.value(
        const Failure<ExpenseDraft>(
          ValidationError(
            userMessage: 'Description must be between 2 and 240 characters.',
            developerMessage: 'Invalid description on editDraft',
          ),
        ),
      );
    }

    return _updateDraft(
      draftId: draftId,
      payload: {
        'amount_paise': ?amount?.paise,
        if (description != null) 'description': description.trim(),
        'category': ?category?.dbValue,
        'payer_member_id': ?payerMemberId,
        if (occurredAt != null) 'occurred_at': occurredAt.toUtc().toIso8601String(),
        'status': ExpenseDraftStatus.edited.dbValue,
      },
      context: 'editDraft',
      fallbackMessage: 'Unable to edit expense draft.',
    );
  }

  @override
  Future<Result<ExpenseDraft>> approveDraft(String draftId) => _updateDraft(
        draftId: draftId,
        payload: {'status': ExpenseDraftStatus.approved.dbValue},
        context: 'approveDraft',
        fallbackMessage: 'Unable to approve expense draft.',
      );

  @override
  Future<Result<ExpenseDraft>> rejectDraft(String draftId) => _updateDraft(
        draftId: draftId,
        payload: {'status': ExpenseDraftStatus.rejected.dbValue},
        context: 'rejectDraft',
        fallbackMessage: 'Unable to reject expense draft.',
      );

  @override
  Future<Result<ExpenseDraft>> markDuplicate(String draftId) => _updateDraft(
        draftId: draftId,
        payload: {'status': ExpenseDraftStatus.duplicate.dbValue},
        context: 'markDuplicate',
        fallbackMessage: 'Unable to mark expense draft as duplicate.',
      );

  @override
  Future<Result<ExpenseDraft>> linkPaymentEvent({
    required String draftId,
    required String paymentEventId,
  }) =>
      _updateDraft(
        draftId: draftId,
        payload: {'payment_event_id': paymentEventId},
        context: 'linkPaymentEvent',
        fallbackMessage: 'Unable to link payment event.',
      );

  @override
  Future<Result<ExpenseDraft>> linkBillInstance({
    required String draftId,
    required String billInstanceId,
  }) =>
      _updateDraft(
        draftId: draftId,
        payload: {'bill_instance_id': billInstanceId},
        context: 'linkBillInstance',
        fallbackMessage: 'Unable to link bill instance.',
      );

  Future<Result<ExpenseDraft>> _updateDraft({
    required String draftId,
    required Map<String, dynamic> payload,
    required String context,
    required String fallbackMessage,
  }) async {
    final client = _client;
    if (client == null) {
      return Failure<ExpenseDraft>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in $context',
        ),
      );
    }

    try {
      final row = await client
          .from('expense_drafts')
          .update(payload)
          .eq('id', draftId)
          .select(_selectCols)
          .single();

      final mapped = _mapDraft(row);
      if (mapped.isSuccess) await _cacheDrafts([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<ExpenseDraft>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: context,
          fallbackMessage: fallbackMessage,
        ),
      );
    }
  }

  Result<ExpenseDraft> _mapDraft(Map<String, dynamic> row) {
    final catRes = ExpenseCategory.fromDbValue(row['category'] as String);
    if (catRes.isFailure) return Failure<ExpenseDraft>(catRes.failureOrNull!);

    final srcRes = ExpenseDraftSource.fromDbValue(row['draft_source'] as String);
    if (srcRes.isFailure) return Failure<ExpenseDraft>(srcRes.failureOrNull!);

    final stRes = ExpenseDraftStatus.fromDbValue(row['status'] as String);
    if (stRes.isFailure) return Failure<ExpenseDraft>(stRes.failureOrNull!);

    return Success<ExpenseDraft>(
      ExpenseDraft(
        id: row['id'] as String,
        flatId: row['flat_id'] as String,
        paymentEventId: row['payment_event_id'] as String?,
        billInstanceId: row['bill_instance_id'] as String?,
        createdBy: row['created_by'] as String,
        payerMemberId: row['payer_member_id'] as String?,
        amount: Money.fromPaise((row['amount_paise'] as num).toInt()),
        description: row['description'] as String,
        category: catRes.valueOrNull!,
        draftSource: srcRes.valueOrNull!,
        status: stRes.valueOrNull!,
        occurredAt: DateTime.parse(row['occurred_at'] as String),
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
      ),
    );
  }

  Future<void> _cacheDrafts(List<ExpenseDraft> drafts) async {
    final db = _db;
    if (db == null || drafts.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedExpenseDrafts,
        drafts
            .map(
              (d) => CachedExpenseDraftsCompanion.insert(
                id: d.id,
                flatId: d.flatId,
                paymentEventId: drift.Value(d.paymentEventId),
                billInstanceId: drift.Value(d.billInstanceId),
                createdBy: d.createdBy,
                payerMemberId: drift.Value(d.payerMemberId),
                amountPaise: d.amount.paise,
                description: d.description,
                category: d.category.dbValue,
                draftSource: d.draftSource.dbValue,
                status: d.status.dbValue,
                occurredAt: d.occurredAt,
                updatedAt: d.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<ExpenseDraft>> _readCachedDrafts(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedExpenseDrafts)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows
        .map(
          (r) => ExpenseDraft(
            id: r.id,
            flatId: r.flatId,
            paymentEventId: r.paymentEventId,
            billInstanceId: r.billInstanceId,
            createdBy: r.createdBy,
            payerMemberId: r.payerMemberId,
            amount: Money.fromPaise(r.amountPaise),
            description: r.description,
            category: ExpenseCategory.fromDbValue(r.category).valueOrNull ??
                ExpenseCategory.other,
            draftSource:
                ExpenseDraftSource.fromDbValue(r.draftSource).valueOrNull ??
                    ExpenseDraftSource.manual,
            status: ExpenseDraftStatus.fromDbValue(r.status).valueOrNull ??
                ExpenseDraftStatus.draft,
            occurredAt: r.occurredAt,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }
}
