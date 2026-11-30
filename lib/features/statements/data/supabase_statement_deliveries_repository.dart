import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/statement_delivery.dart';
import 'statement_deliveries_repository.dart';

final class SupabaseStatementDeliveriesRepository
    implements StatementDeliveriesRepository {
  const SupabaseStatementDeliveriesRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _cols =
      'id, statement_id, flat_id, member_id, channel, status, recipient, subject, external_reference, failure_code, failure_message, attempted_at, delivered_at, created_at, updated_at';

  @override
  Future<Result<List<StatementDelivery>>> getHistory(String statementId) async {
    final client = _client;
    if (client == null) {
      return _readCachedHistory(statementId);
    }
    try {
      final rows = await client
          .from('statement_deliveries')
          .select(_cols)
          .eq('statement_id', statementId)
          .order('attempted_at', ascending: false);

      final items = <StatementDelivery>[];
      for (final raw in rows) {
        final parsed =
            StatementDelivery.fromJson(Map<String, dynamic>.from(raw));
        if (parsed.isFailure) return Failure(parsed.failureOrNull!);
        items.add(parsed.valueOrNull!);
      }
      await _cacheHistory(statementId, items);
      return Success<List<StatementDelivery>>(items);
    } catch (e, st) {
      final mapped = SupabaseErrorMapper.map(e, st, context: 'getHistory');
      if (mapped is NetworkError) {
        final cached = await _readCachedHistory(statementId);
        if (cached.isSuccess && cached.valueOrNull!.isNotEmpty) {
          return cached;
        }
      }
      return Failure<List<StatementDelivery>>(mapped);
    }
  }

  @override
  Future<Result<String>> createAttempt({
    required String statementId,
    required StatementDeliveryChannel channel,
    String? recipient,
    String? subject,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<String>(
        NetworkError(
          userMessage: 'Creating a delivery attempt requires internet access.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final id = await client.rpc(
        'create_statement_delivery_attempt',
        params: {
          'p_statement_id': statementId,
          'p_channel': channel.dbValue,
          'p_recipient': channel.isShare ? null : recipient,
          'p_subject': subject,
        },
      );
      return Success<String>(id as String);
    } catch (e, st) {
      return Failure<String>(
        SupabaseErrorMapper.map(e, st, context: 'createAttempt'),
      );
    }
  }

  @override
  Future<Result<StatementDelivery>> markShared(String deliveryId) async {
    final client = _client;
    if (client == null) {
      return const Failure<StatementDelivery>(
        NetworkError(
          userMessage: 'Updating delivery status requires internet access.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'mark_statement_delivery_shared',
        params: {'p_delivery_id': deliveryId},
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return StatementDelivery.fromJson(map);
    } catch (e, st) {
      return Failure<StatementDelivery>(
        SupabaseErrorMapper.map(e, st, context: 'markShared'),
      );
    }
  }

  @override
  Future<Result<StatementDelivery>> markSent({
    required String deliveryId,
    String? externalReference,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<StatementDelivery>(
        NetworkError(
          userMessage: 'Updating delivery status requires internet access.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'mark_statement_delivery_sent',
        params: {
          'p_delivery_id': deliveryId,
          'p_external_reference': externalReference,
        },
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return StatementDelivery.fromJson(map);
    } catch (e, st) {
      return Failure<StatementDelivery>(
        SupabaseErrorMapper.map(e, st, context: 'markSent'),
      );
    }
  }

  @override
  Future<Result<StatementDelivery>> markFailed({
    required String deliveryId,
    String? failureCode,
    required String failureMessage,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<StatementDelivery>(
        NetworkError(
          userMessage: 'Updating delivery status requires internet access.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'mark_statement_delivery_failed',
        params: {
          'p_delivery_id': deliveryId,
          'p_failure_code': failureCode,
          'p_failure_message': failureMessage,
        },
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return StatementDelivery.fromJson(map);
    } catch (e, st) {
      return Failure<StatementDelivery>(
        SupabaseErrorMapper.map(e, st, context: 'markFailed'),
      );
    }
  }

  @override
  Future<Result<StatementDelivery>> sendEmail({
    required String statementId,
    required String recipientEmail,
    String? idempotencyKey,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<StatementDelivery>(
        NetworkError(
          userMessage: 'Sending statement email requires an internet connection.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final res = await client.functions.invoke(
        'send-statement-email',
        body: {
          'statement_id': statementId,
          'recipient_email': recipientEmail.trim(),
          if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty)
            'idempotency_key': idempotencyKey.trim(),
        },
      );
      final data = res.data;
      if (data is! Map || data['delivery'] is! Map) {
        return const Failure<StatementDelivery>(
          UnknownError(
            userMessage: 'Unexpected response from statement email service.',
            developerMessage: 'Malformed Edge Function response payload',
          ),
        );
      }
      return StatementDelivery.fromJson(
        Map<String, dynamic>.from(data['delivery'] as Map),
      );
    } on sb.FunctionException catch (e) {
      final details = e.details;
      final code = details is Map ? details['error_code'] as String? : null;
      final msg = details is Map ? details['message'] as String? : null;
      if (e.status == 401 || e.status == 403) {
        return Failure<StatementDelivery>(
          AuthorizationError(
            userMessage: msg ?? 'Not authorized to email this statement.',
            developerMessage: 'FunctionException ${e.status}: $code',
          ),
        );
      }
      if (e.status == 429) {
        return Failure<StatementDelivery>(
          ValidationError(
            userMessage: 'Rate limited. Please wait before sending again.',
            developerMessage: 'FunctionException 429: $code',
          ),
        );
      }
      return Failure<StatementDelivery>(
        UnknownError(
          userMessage: msg ?? 'Unable to send statement email.',
          developerMessage: 'FunctionException ${e.status}: $code',
        ),
      );
    } catch (e, st) {
      return Failure<StatementDelivery>(
        SupabaseErrorMapper.map(e, st, context: 'sendEmail'),
      );
    }
  }

  Future<void> _cacheHistory(
    String statementId,
    List<StatementDelivery> items,
  ) async {
    final db = _db;
    if (db == null) return;
    await db.transaction(() async {
      await (db.delete(db.cachedStatementDeliveries)
            ..where((t) => t.statementId.equals(statementId)))
          .go();
      for (final d in items) {
        await db.into(db.cachedStatementDeliveries).insertOnConflictUpdate(
              CachedStatementDeliveriesCompanion.insert(
                id: d.id,
                statementId: d.statementId,
                flatId: d.flatId,
                memberId: d.memberId,
                channel: d.channel.dbValue,
                status: d.status.dbValue,
                recipient: drift.Value(d.recipient),
                subject: drift.Value(d.subject),
                externalReference: drift.Value(d.externalReference),
                failureCode: drift.Value(d.failureCode),
                failureMessage: drift.Value(d.failureMessage),
                attemptedAt: d.attemptedAt,
                deliveredAt: drift.Value(d.deliveredAt),
                createdAt: d.createdAt,
                updatedAt: d.updatedAt,
              ),
            );
      }
    });
  }

  Future<Result<List<StatementDelivery>>> _readCachedHistory(
    String statementId,
  ) async {
    final db = _db;
    if (db == null) {
      return const Success<List<StatementDelivery>>(<StatementDelivery>[]);
    }
    final rows = await (db.select(db.cachedStatementDeliveries)
          ..where((t) => t.statementId.equals(statementId))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.attemptedAt)]))
        .get();

    final list = <StatementDelivery>[];
    for (final r in rows) {
      final chRes = StatementDeliveryChannel.fromDbValue(r.channel);
      final stRes = StatementDeliveryStatus.fromDbValue(r.status);
      if (chRes.isFailure || stRes.isFailure) continue;
      list.add(
        StatementDelivery(
          id: r.id,
          statementId: r.statementId,
          flatId: r.flatId,
          memberId: r.memberId,
          channel: chRes.valueOrNull!,
          status: stRes.valueOrNull!,
          recipient: r.recipient,
          subject: r.subject,
          externalReference: r.externalReference,
          failureCode: r.failureCode,
          failureMessage: r.failureMessage,
          attemptedAt: r.attemptedAt,
          deliveredAt: r.deliveredAt,
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
        ),
      );
    }
    return Success<List<StatementDelivery>>(list);
  }
}
