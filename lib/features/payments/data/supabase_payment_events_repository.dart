import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../../data/local/database.dart';
import '../domain/payment_event_models.dart';
import '../domain/payment_events_repository.dart';

/// Supabase-backed implementation of [PaymentEventsRepository] with Drift read cache.
final class SupabasePaymentEventsRepository implements PaymentEventsRepository {
  const SupabasePaymentEventsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _selectCols =
      'id, flat_id, bill_instance_id, amount_paise, occurred_at, detected_at, payment_method, source, reference, reference_hash, status, created_by, created_at, updated_at';

  @override
  Future<Result<List<PaymentEvent>>> getFlatPaymentEvents(String flatId) async {
    final client = _client;
    if (client == null) {
      return const Failure<List<PaymentEvent>>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in getFlatPaymentEvents',
        ),
      );
    }

    try {
      final rows = await client
          .from('payment_events')
          .select(_selectCols)
          .eq('flat_id', flatId)
          .order('occurred_at', ascending: false);

      final events = <PaymentEvent>[];
      for (final row in rows) {
        final mapped = _mapEvent(row);
        if (mapped.isFailure) return Failure<List<PaymentEvent>>(mapped.failureOrNull!);
        events.add(mapped.valueOrNull!);
      }
      await _cacheEvents(events);
      return Success<List<PaymentEvent>>(events);
    } catch (e, st) {
      final cached = await _readCachedEvents(flatId);
      if (cached.isNotEmpty) return Success<List<PaymentEvent>>(cached);
      return Failure<List<PaymentEvent>>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'getFlatPaymentEvents',
          fallbackMessage: 'Unable to load payment events.',
        ),
      );
    }
  }

  @override
  Future<Result<PaymentEvent>> createPaymentEvent({
    required String flatId,
    String? billInstanceId,
    required Money amount,
    required DateTime occurredAt,
    required PaymentMethod paymentMethod,
    required PaymentSource source,
    String? reference,
    String? referenceHash,
    PaymentEventStatus status = PaymentEventStatus.detected,
  }) async {
    final check = PaymentEventValidators.validateCreate(
      amount: amount,
      occurredAt: occurredAt,
      reference: reference,
      referenceHash: referenceHash,
      status: status,
      billInstanceId: billInstanceId,
    );
    if (check.isFailure) return Failure<PaymentEvent>(check.failureOrNull!);

    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const Failure<PaymentEvent>(
        AuthenticationError(
          userMessage: 'Please sign in to record a payment event.',
          developerMessage: 'SupabaseClient or currentUser is null in createPaymentEvent',
        ),
      );
    }

    try {
      final row = await client
          .from('payment_events')
          .insert({
            'flat_id': flatId,
            'bill_instance_id': ?billInstanceId,
            'amount_paise': amount.paise,
            'occurred_at': occurredAt.toUtc().toIso8601String(),
            'payment_method': paymentMethod.dbValue,
            'source': source.dbValue,
            if (reference != null) 'reference': reference.trim(),
            'reference_hash': ?referenceHash,
            'status': status.dbValue,
            'created_by': userId,
          })
          .select(_selectCols)
          .single();

      final mapped = _mapEvent(row);
      if (mapped.isSuccess) await _cacheEvents([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<PaymentEvent>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: 'createPaymentEvent',
          fallbackMessage: 'Unable to record payment event.',
        ),
      );
    }
  }

  @override
  Future<Result<PaymentEvent>> linkToBillInstance({
    required String eventId,
    required String billInstanceId,
  }) {
    return _updateStatus(
      eventId: eventId,
      payload: {
        'bill_instance_id': billInstanceId,
        'status': PaymentEventStatus.linked.dbValue,
      },
      context: 'linkToBillInstance',
      fallbackMessage: 'Unable to link payment event to bill.',
    );
  }

  @override
  Future<Result<PaymentEvent>> rejectEvent(String eventId) {
    return _updateStatus(
      eventId: eventId,
      payload: {'status': PaymentEventStatus.rejected.dbValue},
      context: 'rejectEvent',
      fallbackMessage: 'Unable to reject payment event.',
    );
  }

  @override
  Future<Result<PaymentEvent>> markDuplicate(String eventId) {
    return _updateStatus(
      eventId: eventId,
      payload: {'status': PaymentEventStatus.duplicate.dbValue},
      context: 'markDuplicate',
      fallbackMessage: 'Unable to mark payment event as duplicate.',
    );
  }

  Future<Result<PaymentEvent>> _updateStatus({
    required String eventId,
    required Map<String, dynamic> payload,
    required String context,
    required String fallbackMessage,
  }) async {
    final client = _client;
    if (client == null) {
      return Failure<PaymentEvent>(
        AuthenticationError(
          userMessage: 'Backend is not configured.',
          developerMessage: 'SupabaseClient is null in $context',
        ),
      );
    }

    try {
      final row = await client
          .from('payment_events')
          .update(payload)
          .eq('id', eventId)
          .select(_selectCols)
          .single();

      final mapped = _mapEvent(row);
      if (mapped.isSuccess) await _cacheEvents([mapped.valueOrNull!]);
      return mapped;
    } catch (e, st) {
      return Failure<PaymentEvent>(
        SupabaseErrorMapper.map(
          e,
          st,
          context: context,
          fallbackMessage: fallbackMessage,
        ),
      );
    }
  }

  Result<PaymentEvent> _mapEvent(Map<String, dynamic> row) {
    final methodRes = PaymentMethod.fromDbValue(row['payment_method'] as String);
    if (methodRes.isFailure) return Failure<PaymentEvent>(methodRes.failureOrNull!);

    final sourceRes = PaymentSource.fromDbValue(row['source'] as String);
    if (sourceRes.isFailure) return Failure<PaymentEvent>(sourceRes.failureOrNull!);

    final statusRes = PaymentEventStatus.fromDbValue(row['status'] as String);
    if (statusRes.isFailure) return Failure<PaymentEvent>(statusRes.failureOrNull!);

    return Success<PaymentEvent>(
      PaymentEvent(
        id: row['id'] as String,
        flatId: row['flat_id'] as String,
        billInstanceId: row['bill_instance_id'] as String?,
        amount: Money.fromPaise((row['amount_paise'] as num).toInt()),
        occurredAt: DateTime.parse(row['occurred_at'] as String),
        detectedAt: DateTime.parse(row['detected_at'] as String),
        paymentMethod: methodRes.valueOrNull!,
        source: sourceRes.valueOrNull!,
        reference: row['reference'] as String?,
        referenceHash: row['reference_hash'] as String?,
        status: statusRes.valueOrNull!,
        createdBy: row['created_by'] as String,
        createdAt: DateTime.parse(row['created_at'] as String),
        updatedAt: DateTime.parse(row['updated_at'] as String),
      ),
    );
  }

  Future<void> _cacheEvents(List<PaymentEvent> events) async {
    final db = _db;
    if (db == null || events.isEmpty) return;
    await db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        db.cachedPaymentEvents,
        events
            .map(
              (e) => CachedPaymentEventsCompanion.insert(
                id: e.id,
                flatId: e.flatId,
                billInstanceId: drift.Value(e.billInstanceId),
                amountPaise: e.amount.paise,
                occurredAt: e.occurredAt,
                detectedAt: e.detectedAt,
                paymentMethod: e.paymentMethod.dbValue,
                source: e.source.dbValue,
                reference: drift.Value(e.reference),
                referenceHash: drift.Value(e.referenceHash),
                status: e.status.dbValue,
                createdBy: e.createdBy,
                updatedAt: e.updatedAt,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<PaymentEvent>> _readCachedEvents(String flatId) async {
    final db = _db;
    if (db == null) return const [];
    final rows = await (db.select(db.cachedPaymentEvents)
          ..where((t) => t.flatId.equals(flatId)))
        .get();
    return rows
        .map(
          (r) => PaymentEvent(
            id: r.id,
            flatId: r.flatId,
            billInstanceId: r.billInstanceId,
            amount: Money.fromPaise(r.amountPaise),
            occurredAt: r.occurredAt,
            detectedAt: r.detectedAt,
            paymentMethod: PaymentMethod.fromDbValue(r.paymentMethod).valueOrNull ??
                PaymentMethod.other,
            source: PaymentSource.fromDbValue(r.source).valueOrNull ??
                PaymentSource.other,
            reference: r.reference,
            referenceHash: r.referenceHash,
            status: PaymentEventStatus.fromDbValue(r.status).valueOrNull ??
                PaymentEventStatus.detected,
            createdBy: r.createdBy,
            createdAt: r.updatedAt,
            updatedAt: r.updatedAt,
          ),
        )
        .toList();
  }
}
