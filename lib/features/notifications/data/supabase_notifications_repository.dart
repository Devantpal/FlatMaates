import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/app_notification.dart';
import 'notifications_repository.dart';

final class SupabaseNotificationsRepository implements NotificationsRepository {
  const SupabaseNotificationsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _cols =
      'id, user_id, flat_id, event_type, title, body, entity_type, entity_id, status, read_at, dedup_key, created_at';

  @override
  Future<Result<List<AppNotification>>> getMyNotifications() async {
    final client = _client;
    if (client == null) {
      return _readCached();
    }
    try {
      final rows = await client
          .from('notifications')
          .select(_cols)
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .limit(100);

      final items = <AppNotification>[];
      for (final raw in rows) {
        final parsed = AppNotification.fromJson(Map<String, dynamic>.from(raw));
        if (parsed.isFailure) return Failure(parsed.failureOrNull!);
        items.add(parsed.valueOrNull!);
      }
      await _cache(items);
      return Success<List<AppNotification>>(items);
    } catch (e, st) {
      final mapped =
          SupabaseErrorMapper.map(e, st, context: 'getMyNotifications');
      if (mapped is NetworkError) {
        final cached = await _readCached();
        if (cached.isSuccess && cached.valueOrNull!.isNotEmpty) {
          return cached;
        }
      }
      return Failure<List<AppNotification>>(mapped);
    }
  }

  @override
  Future<Result<AppNotification>> markAsRead(String notificationId) async {
    final client = _client;
    if (client == null) {
      return const Failure<AppNotification>(
        NetworkError(
          userMessage: 'Syncing read state requires an internet connection.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'mark_notification_read',
        params: {'p_notification_id': notificationId},
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      final parsed = AppNotification.fromJson(map);
      if (parsed.isSuccess) {
        await _upsertCached(parsed.valueOrNull!);
      }
      return parsed;
    } catch (e, st) {
      return Failure<AppNotification>(
        SupabaseErrorMapper.map(e, st, context: 'markNotificationRead'),
      );
    }
  }

  @override
  Future<Result<int>> markAllAsRead() async {
    final client = _client;
    if (client == null) {
      return const Failure<int>(
        NetworkError(
          userMessage: 'Syncing read state requires an internet connection.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc('mark_all_notifications_read');
      final count = (raw as num).toInt();
      final db = _db;
      if (db != null) {
        final now = DateTime.now().toUtc();
        await (db.update(db.cachedNotifications)
              ..where((t) => t.status.equals('UNREAD')))
            .write(
          CachedNotificationsCompanion(
            status: const drift.Value('READ'),
            readAt: drift.Value(now),
          ),
        );
      }
      return Success<int>(count);
    } catch (e, st) {
      return Failure<int>(
        SupabaseErrorMapper.map(e, st, context: 'markAllNotificationsRead'),
      );
    }
  }

  @override
  Future<Result<NotificationPreferences>> getPreferences() async {
    final client = _client;
    if (client == null) {
      return const Success<NotificationPreferences>(NotificationPreferences());
    }
    try {
      final rows = await client
          .from('notification_preferences')
          .select(
            'expense_notifications, settlement_notifications, personal_transaction_notifications, personal_repayment_notifications, statement_notifications',
          )
          .limit(1);
      if (rows.isEmpty) {
        return const Success<NotificationPreferences>(
          NotificationPreferences(),
        );
      }
      return Success<NotificationPreferences>(
        NotificationPreferences.fromJson(Map<String, dynamic>.from(rows.first)),
      );
    } catch (e, st) {
      return Failure<NotificationPreferences>(
        SupabaseErrorMapper.map(e, st, context: 'getNotificationPreferences'),
      );
    }
  }

  @override
  Future<Result<NotificationPreferences>> updatePreferences(
    NotificationPreferences preferences,
  ) async {
    final client = _client;
    if (client == null) {
      return const Failure<NotificationPreferences>(
        NetworkError(
          userMessage: 'Updating preferences requires an internet connection.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'upsert_notification_preferences',
        params: {
          'p_expense_notifications': preferences.expenseNotifications,
          'p_settlement_notifications': preferences.settlementNotifications,
          'p_personal_transaction_notifications':
              preferences.personalTransactionNotifications,
          'p_personal_repayment_notifications':
              preferences.personalRepaymentNotifications,
          'p_statement_notifications': preferences.statementNotifications,
        },
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return Success<NotificationPreferences>(
        NotificationPreferences.fromJson(map),
      );
    } catch (e, st) {
      return Failure<NotificationPreferences>(
        SupabaseErrorMapper.map(e, st, context: 'updateNotificationPreferences'),
      );
    }
  }

  Future<void> _upsertCached(AppNotification n) async {
    final db = _db;
    if (db == null) return;
    await db.into(db.cachedNotifications).insertOnConflictUpdate(
          CachedNotificationsCompanion.insert(
            id: n.id,
            userId: n.userId,
            flatId: drift.Value(n.flatId),
            eventType: n.eventType.dbValue,
            title: n.title,
            body: n.body,
            entityType: n.entityType,
            entityId: n.entityId,
            status: n.status.dbValue,
            readAt: drift.Value(n.readAt),
            dedupKey: n.dedupKey,
            createdAt: n.createdAt,
          ),
        );
  }

  Future<void> _cache(List<AppNotification> items) async {
    final db = _db;
    if (db == null) return;
    await db.transaction(() async {
      await db.delete(db.cachedNotifications).go();
      for (final n in items) {
        await _upsertCached(n);
      }
    });
  }

  Future<Result<List<AppNotification>>> _readCached() async {
    final db = _db;
    if (db == null) {
      return const Success<List<AppNotification>>(<AppNotification>[]);
    }
    final rows = await (db.select(db.cachedNotifications)
          ..orderBy([
            (t) => drift.OrderingTerm.desc(t.createdAt),
            (t) => drift.OrderingTerm.desc(t.id),
          ]))
        .get();

    final list = <AppNotification>[];
    for (final r in rows) {
      final ev = NotificationEventType.fromDbValue(r.eventType);
      final st = NotificationStatus.fromDbValue(r.status);
      if (ev.isFailure || st.isFailure) continue;
      list.add(
        AppNotification(
          id: r.id,
          userId: r.userId,
          flatId: r.flatId,
          eventType: ev.valueOrNull!,
          title: r.title,
          body: r.body,
          entityType: r.entityType,
          entityId: r.entityId,
          status: st.valueOrNull!,
          readAt: r.readAt,
          dedupKey: r.dedupKey,
          createdAt: r.createdAt,
        ),
      );
    }
    return Success<List<AppNotification>>(list);
  }
}
