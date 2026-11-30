import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/database.dart';
import '../../payments/domain/payment_event_models.dart';
import '../domain/settlement_models.dart';
import 'settlements_repository.dart';

/// Supabase-backed implementation of [SettlementsRepository] with Drift read cache.
final class SupabaseSettlementsRepository implements SettlementsRepository {
  const SupabaseSettlementsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, flat_id, from_member_id, to_member_id, amount_paise, status, payment_method, reference, note, initiated_at, confirmed_at, created_by, created_at, updated_at';

  @override
  Future<Result<List<Settlement>>> getFlatSettlements(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<Settlement>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatSettlements',
        ),
      );
    }

    try {
      final rows = await client
          .from('settlements')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .order('initiated_at', ascending: false);

      final items = <Settlement>[];
      for (final row in rows) {
        final mapped = _mapSettlement(row);
        if (mapped.isFailure) return Failure<List<Settlement>>(mapped.failureOrNull!);
        items.add(mapped.valueOrNull!);
      }
      await _cacheSettlements(items);
      return Success<List<Settlement>>(items);
    } catch (e, st) {
      final cached = await _readCached(flatId);
      if (cached.isNotEmpty) return Success<List<Settlement>>(cached);
      return Failure<List<Settlement>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatSettlements',
          fallbackMessage: 'Unable to load settlements.',
        ),
      );
    }
  }

  @override
  Future<Result<Settlement>> createSettlement({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
    PaymentMethod paymentMethod = PaymentMethod.upi,
    String? reference,
    String? note,
  }) async {
    final check = SettlementValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amount: amount,
      reference: reference,
      note: note,
    );
    if (check.isFailure) return Failure<Settlement>(check.failureOrNull!);

    final client = _client;
    if (client == null) {
      return const Failure<Settlement>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in createSettlement',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'create_settlement',
        params: {
          'p_flat_id': flatId,
          'p_from_member_id': fromMemberId,
          'p_to_member_id': toMemberId,
          'p_amount_paise': amount.paise,
          'p_payment_method': paymentMethod.dbValue,
          'p_reference': reference?.trim().isEmpty == true ? null : reference?.trim(),
          'p_note': note?.trim().isEmpty == true ? null : note?.trim(),
        },
      );
      final mapped = _mapSettlement(Map<String, dynamic>.from(res as Map));
      if (mapped.isSuccess) await _cacheSettlements([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<Settlement>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createSettlement',
          fallbackMessage: 'Unable to create settlement.',
        ),
      );
    }
  }

  @override
  Future<Result<Settlement>> completeSettlement({
    required String settlementId,
    PaymentMethod? paymentMethod,
    String? reference,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<Settlement>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in completeSettlement',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'complete_settlement',
        params: {
          'p_settlement_id': settlementId,
          'p_payment_method': paymentMethod?.dbValue,
          'p_reference': reference?.trim().isEmpty == true ? null : reference?.trim(),
        },
      );
      final mapped = _mapSettlement(Map<String, dynamic>.from(res as Map));
      if (mapped.isSuccess) await _cacheSettlements([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<Settlement>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'completeSettlement',
          fallbackMessage: 'Unable to complete settlement.',
        ),
      );
    }
  }

  @override
  Future<Result<Settlement>> cancelSettlement(String settlementId) async {
    final client = _client;
    if (client == null) {
      return const Failure<Settlement>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in cancelSettlement',
        ),
      );
    }

    try {
      final res = await client.rpc(
        'cancel_settlement',
        params: {'p_settlement_id': settlementId},
      );
      final mapped = _mapSettlement(Map<String, dynamic>.from(res as Map));
      if (mapped.isSuccess) await _cacheSettlements([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<Settlement>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'cancelSettlement',
          fallbackMessage: 'Unable to cancel settlement.',
        ),
      );
    }
  }

  Result<Settlement> _mapSettlement(Map<String, dynamic> row) {
    final stRes = SettlementStatus.fromDbValue(row['status'] as String);
    if (stRes.isFailure) return Failure<Settlement>(stRes.failureOrNull!);

    final pmRes = PaymentMethod.fromDbValue(row['payment_method'] as String);
    if (pmRes.isFailure) return Failure<Settlement>(pmRes.failureOrNull!);

    return Success<Settlement>(
      Settlement(
        id: row['id'] as String,
        flatId: row['flat_id'] as String,
        fromMemberId: row['from_member_id'] as String,
        toMemberId: row['to_member_id'] as String,
        amount: Money.fromPaise((row['amount_paise'] as num).toInt()),
        status: stRes.valueOrNull!,
        paymentMethod: pmRes.valueOrNull!,
        reference: row['reference'] as String?,
        note: row['note'] as String?,
        initiatedAt: DateTime.parse(row['initiated_at'] as String),
        confirmedAt: row['confirmed_at'] == null
            ? null
            : DateTime.parse(row['confirmed_at'] as String),
        createdBy: row['created_by'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
      ),
    );
  }

  Future<void> _cacheSettlements(List<Settlement> items) async {
    final db = _db;
    if (db == null || items.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedSettlements,
        items
            .map(
              (s) => CachedSettlementsCompanion.insert(
                id: s.id,
                flatId: s.flatId,
                fromMemberId: s.fromMemberId,
                toMemberId: s.toMemberId,
                amountPaise: s.amount.paise,
                status: s.status.dbValue,
                paymentMethod: s.paymentMethod.dbValue,
                reference: drift.Value(s.reference),
                note: drift.Value(s.note),
                initiatedAt: s.initiatedAt,
                confirmedAt: drift.Value(s.confirmedAt),
                createdBy: s.createdBy,
                updatedAt: s.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<Settlement>> _readCached(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedSettlements)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows
        .map(
          (r) => Settlement(
            id: r.id,
            flatId: r.flatId,
            fromMemberId: r.fromMemberId,
            toMemberId: r.toMemberId,
            amount: Money.fromPaise(r.amountPaise),
            status: SettlementStatus.fromDbValue(r.status).valueOrNull ??
                SettlementStatus.pending,
            paymentMethod:
                PaymentMethod.fromDbValue(r.paymentMethod).valueOrNull ??
                    PaymentMethod.upi,
            reference: r.reference,
            note: r.note,
            initiatedAt: r.initiatedAt,
            confirmedAt: r.confirmedAt,
            createdBy: r.createdBy,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }
}
