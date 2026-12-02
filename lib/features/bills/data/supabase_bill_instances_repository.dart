import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/database.dart';
import '../domain/bill_instance_models.dart';
import '../domain/bill_instances_repository.dart';

/// Supabase-backed implementation of [BillInstancesRepository] with Drift cache.
final class SupabaseBillInstancesRepository implements BillInstancesRepository {
  const SupabaseBillInstancesRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, actual_amount_paise, due_date, status, paid_at, created_by, created_at, updated_at';

  @override
  Future<Result<List<BillInstance>>> getFlatBillInstances(
    String flatId, {
    DateTime? billingMonth,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<BillInstance>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatBillInstances',
        ),
      );
    }

    try {
      var query = client
          .from('bill_instances')
          .select(_selectCols)
          .eq('flat_id', flatId);

      if (billingMonth != null) {
        final norm = BillInstanceValidators.normalizeBillingMonth(billingMonth);
        query = query.eq('billing_month', _formatDate(norm));
      }

      final rows = await query.order('due_date', ascending: true);
      final instances = <BillInstance>[];
      for (final row in rows) {
        final mapped = _mapInstance(row);
        if (mapped.isFailure) {
          return Failure<List<BillInstance>>(mapped.failureOrNull!);
        }
        instances.add(mapped.valueOrNull!);
      }

      await _cacheInstances(instances);
      return Success<List<BillInstance>>(instances);
    } catch (e, st) {
      final cached = await _readCachedInstances(flatId, billingMonth);
      if (cached.isNotEmpty) {
        return Success<List<BillInstance>>(cached);
      }
      return Failure<List<BillInstance>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatBillInstances',
          fallbackMessage: 'Unable to load monthly bill instances.',
        ),
      );
    }
  }

  @override
  Future<Result<BillInstance>> createBillInstance({
    required String flatId,
    required String recurringBillId,
    required DateTime billingMonth,
    required Money expectedAmount,
    required DateTime dueDate,
  }) async {
    final normMonth = BillInstanceValidators.normalizeBillingMonth(billingMonth);
    final check = BillInstanceValidators.validateCreate(
      billingMonth: normMonth,
      expectedAmount: expectedAmount,
      status: BillInstanceStatus.pending,
    );
    if (check.isFailure) return Failure<BillInstance>(check.failureOrNull!);

    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const Failure<BillInstance>(
        AuthenticationError(
          userMessage: 'Please sign in to create a bill instance.',
          developerMessage: 'SupabaseClient or currentUser is null in createBillInstance',
        ),
      );
    }

    try {
      final row = await client
          .from('bill_instances')
          .insert({
            'flat_id': flatId,
            'recurring_bill_id': recurringBillId,
            'billing_month': _formatDate(normMonth),
            'expected_amount_paise': expectedAmount.paise,
            'due_date': _formatDate(dueDate),
            'status': BillInstanceStatus.pending.dbValue,
            'created_by': userId,
          })
          .select(_selectCols)
          .single();

      final mapped = _mapInstance(row);
      if (mapped.isSuccess) await _cacheInstances([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<BillInstance>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createBillInstance',
          fallbackMessage: 'Unable to create bill instance.',
        ),
      );
    }
  }

  @override
  Future<Result<BillInstance>> markPaid({
    required String instanceId,
    required Money actualAmount,
    DateTime? paidAt,
  }) async {
    if (!actualAmount.isPositive) {
      return const Failure<BillInstance>(
        ValidationError(
          userMessage: 'Actual amount must be greater than zero.',
          developerMessage: 'actualAmount must be > 0 paise',
        ),
      );
    }

    final client = _client;
    if (client == null) {
      return const Failure<BillInstance>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in markPaid',
        ),
      );
    }

    try {
      final effectivePaidAt = (paidAt ?? DateTime.now().toUtc()).toUtc();
      final row = await client
          .from('bill_instances')
          .update({
            'actual_amount_paise': actualAmount.paise,
            'status': BillInstanceStatus.paid.dbValue,
            'paid_at': effectivePaidAt.toIso8601String(),
          })
          .eq('id', instanceId)
          .select(_selectCols)
          .single();

      final mapped = _mapInstance(row);
      if (mapped.isSuccess) await _cacheInstances([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<BillInstance>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'markPaid',
          fallbackMessage: 'Unable to mark bill instance as paid.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> markPaidWithExpense({
    required String instanceId,
    required Money actualAmount,
    String? payerMemberId,
    DateTime? paidAt,
  }) async {
    if (!actualAmount.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Actual amount must be greater than zero.',
          developerMessage: 'actualAmount must be > 0 paise',
        ),
      );
    }

    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in markPaidWithExpense',
        ),
      );
    }

    try {
      await client.rpc(
        'mark_bill_instance_paid_with_expense',
        params: {
          'p_instance_id': instanceId,
          'p_actual_amount_paise': actualAmount.paise,
          'p_payer_member_id': payerMemberId,
          'p_paid_at':
              (paidAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        },
      );
      return const Success<void>(null);
    } catch (e, st) {
      return Failure<void>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'markPaidWithExpense',
          fallbackMessage: 'Unable to mark bill as paid.',
        ),
      );
    }
  }

  @override
  Future<Result<BillInstance>> updateStatus({
    required String instanceId,
    required BillInstanceStatus status,
  }) async {
    if (status == BillInstanceStatus.paid) {
      return const Failure<BillInstance>(
        ValidationError(
          userMessage: 'Use markPaid to mark an instance as PAID.',
          developerMessage: 'updateStatus cannot set PAID without paidAt/actualAmount',
        ),
      );
    }

    final client = _client;
    if (client == null) {
      return const Failure<BillInstance>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in updateStatus',
        ),
      );
    }

    try {
      final row = await client
          .from('bill_instances')
          .update({
            'status': status.dbValue,
            'paid_at': null,
          })
          .eq('id', instanceId)
          .select(_selectCols)
          .single();

      final mapped = _mapInstance(row);
      if (mapped.isSuccess) await _cacheInstances([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<BillInstance>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'updateStatus',
          fallbackMessage: 'Unable to update bill instance status.',
        ),
      );
    }
  }

  Result<BillInstance> _mapInstance(Map<String, dynamic> row) {
    final statusRes = BillInstanceStatus.fromDbValue(row['status'] as String);
    if (statusRes.isFailure) return Failure<BillInstance>(statusRes.failureOrNull!);

    return Success<BillInstance>(
      BillInstance(
        id: row['id'] as String,
        flatId: row['flat_id'] as String,
        recurringBillId: row['recurring_bill_id'] as String,
        billingMonth: DateTime.parse(row['billing_month'] as String),
        expectedAmount: Money.fromPaise((row['expected_amount_paise'] as num).toInt()),
        actualAmount: row['actual_amount_paise'] == null
            ? null
            : Money.fromPaise((row['actual_amount_paise'] as num).toInt()),
        dueDate: DateTime.parse(row['due_date'] as String),
        status: statusRes.valueOrNull!,
        paidAt: row['paid_at'] == null
            ? null
            : DateTime.parse(row['paid_at'] as String),
        createdBy: row['created_by'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
      ),
    );
  }

  Future<void> _cacheInstances(List<BillInstance> instances) async {
    final db = _db;
    if (db == null || instances.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedBillInstances,
        instances
            .map(
              (i) => CachedBillInstancesCompanion.insert(
                id: i.id,
                flatId: i.flatId,
                recurringBillId: i.recurringBillId,
                billingMonth: i.billingMonth,
                expectedAmountPaise: i.expectedAmount.paise,
                actualAmountPaise: drift.Value(i.actualAmount?.paise),
                dueDate: i.dueDate,
                status: i.status.dbValue,
                paidAt: drift.Value(i.paidAt),
                createdBy: i.createdBy,
                updatedAt: i.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<BillInstance>> _readCachedInstances(
    String flatId,
    DateTime? billingMonth,
  ) async {
    final db = _db;
    if (db == null) return const [];
    final query = db.select(db.cachedBillInstances)
      ..where((t) => t.flatId.equals(flatId));
    final rows = await query.get();
    final norm = billingMonth == null
        ? null
        : BillInstanceValidators.normalizeBillingMonth(billingMonth);
    return rows
        .where(
          (r) =>
              norm == null ||
              (r.billingMonth.year == norm.year &&
                  r.billingMonth.month == norm.month),
        )
        .map(
          (r) => BillInstance(
            id: r.id,
            flatId: r.flatId,
            recurringBillId: r.recurringBillId,
            billingMonth: r.billingMonth,
            expectedAmount: Money.fromPaise(r.expectedAmountPaise),
            actualAmount: r.actualAmountPaise == null
                ? null
                : Money.fromPaise(r.actualAmountPaise!),
            dueDate: r.dueDate,
            status: BillInstanceStatus.fromDbValue(r.status).valueOrNull ??
                BillInstanceStatus.pending,
            paidAt: r.paidAt,
            createdBy: r.createdBy,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }

  String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
