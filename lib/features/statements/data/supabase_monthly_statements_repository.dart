import 'package:drift/drift.dart' as drift;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart';
import '../domain/monthly_closing_run.dart';
import '../domain/monthly_statement_models.dart';
import 'monthly_statements_repository.dart';

/// Supabase-backed implementation of [MonthlyStatementsRepository] with a
/// non-authoritative Drift read cache (`CachedMonthlyStatements`).
///
/// Generation (`generate_monthly_statement`) and finalization
/// (`finalize_monthly_statement`) are strictly online-only authoritative RPCs.
final class SupabaseMonthlyStatementsRepository
    implements MonthlyStatementsRepository {
  const SupabaseMonthlyStatementsRepository(this._client, [this._db]);

  final sb.SupabaseClient? _client;
  final AppDatabase? _db;

  static const _stmtCols =
      'id, flat_id, billing_month, period_start_at, period_end_at, status, generated_at, generated_by, finalized_at, finalized_by, total_expense_paise, total_credits_paise, total_debits_paise, total_completed_settlement_paise, total_pending_settlement_paise, total_cancelled_settlement_paise, closing_net_balance_paise';

  @override
  Future<Result<List<MonthlyStatement>>> listStatementsForFlat(
    String flatId,
  ) async {
    final client = _client;
    if (client == null) {
      return _readCachedStatements(flatId);
    }
    try {
      final rows = await client
          .from('monthly_statements')
          .select(_stmtCols)
          .eq('flat_id', flatId)
          .order('billing_month', ascending: false);

      final statements = <MonthlyStatement>[];
      for (final raw in rows) {
        final parsed = MonthlyStatement.fromJson(Map<String, dynamic>.from(raw));
        if (parsed.isFailure) return Failure(parsed.failureOrNull!);
        statements.add(parsed.valueOrNull!);
      }

      await _cacheStatements(flatId, statements);
      return Success<List<MonthlyStatement>>(statements);
    } catch (e, st) {
      final mapped =
          SupabaseErrorMapper.map(e, st, context: 'listStatementsForFlat');
      if (mapped is NetworkError) {
        final cached = await _readCachedStatements(flatId);
        if (cached.isSuccess && cached.valueOrNull!.isNotEmpty) {
          return cached;
        }
      }
      return Failure<List<MonthlyStatement>>(mapped);
    }
  }

  @override
  Future<Result<MonthlyStatementDetail?>> getStatementDetail({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<MonthlyStatementDetail?>(
        NetworkError(
          userMessage: 'Connect to the internet to load statement details.',
          developerMessage: 'SupabaseClient is null',
        ),
      );
    }
    try {
      final rawStmt = await client
          .from('monthly_statements')
          .select(_stmtCols)
          .eq('flat_id', flatId)
          .eq('billing_month', billingMonth.value)
          .maybeSingle();

      if (rawStmt == null) {
        return const Success<MonthlyStatementDetail?>(null);
      }

      final stmtRes =
          MonthlyStatement.fromJson(Map<String, dynamic>.from(rawStmt));
      if (stmtRes.isFailure) return Failure(stmtRes.failureOrNull!);
      final stmt = stmtRes.valueOrNull!;

      final rawCats = await client
          .from('monthly_statement_categories')
          .select('id, statement_id, flat_id, category, total_paise, expense_count')
          .eq('statement_id', stmt.id)
          .order('total_paise', ascending: false);

      final categories = <StatementCategorySummary>[];
      for (final raw in rawCats) {
        final catRes =
            StatementCategorySummary.fromJson(Map<String, dynamic>.from(raw));
        if (catRes.isFailure) return Failure(catRes.failureOrNull!);
        categories.add(catRes.valueOrNull!);
      }

      final rawMembers = await client
          .from('monthly_statement_members')
          .select(
            'id, statement_id, flat_id, member_id, total_paid_paise, total_share_paise, net_position_paise, settlement_paid_paise, settlement_received_paise, closing_outstanding_paise',
          )
          .eq('statement_id', stmt.id);

      final members = rawMembers
          .map((r) => StatementMemberSummary.fromJson(Map<String, dynamic>.from(r)))
          .toList(growable: false);

      return Success<MonthlyStatementDetail?>(
        MonthlyStatementDetail(
          statement: stmt,
          categories: categories,
          members: members,
        ),
      );
    } catch (e, st) {
      return Failure<MonthlyStatementDetail?>(
        SupabaseErrorMapper.map(e, st, context: 'getStatementDetail'),
      );
    }
  }

  @override
  Future<Result<MonthlyStatement>> generateStatement({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<MonthlyStatement>(
        NetworkError(
          userMessage: 'Generating a monthly statement requires an internet connection.',
          developerMessage: 'Online-only RPC: SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'generate_monthly_statement',
        params: {
          'p_flat_id': flatId,
          'p_billing_month': billingMonth.value,
        },
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return MonthlyStatement.fromJson(map);
    } catch (e, st) {
      return Failure<MonthlyStatement>(
        SupabaseErrorMapper.map(e, st, context: 'generateStatement'),
      );
    }
  }

  @override
  Future<Result<MonthlyStatement>> finalizeStatement({
    required String statementId,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<MonthlyStatement>(
        NetworkError(
          userMessage: 'Finalizing a monthly statement requires an internet connection.',
          developerMessage: 'Online-only RPC: SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'finalize_monthly_statement',
        params: {'p_statement_id': statementId},
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return MonthlyStatement.fromJson(map);
    } catch (e, st) {
      return Failure<MonthlyStatement>(
        SupabaseErrorMapper.map(e, st, context: 'finalizeStatement'),
      );
    }
  }

  @override
  Future<Result<List<MonthlyClosingRun>>> listClosingRunsForFlat(
    String flatId,
  ) async {
    final client = _client;
    if (client == null) {
      return const Success<List<MonthlyClosingRun>>(<MonthlyClosingRun>[]);
    }
    try {
      final rows = await client
          .from('monthly_closing_runs')
          .select(
            'id, flat_id, billing_month, period_start_at, period_end_at, statement_id, status, execution_context, attempt_count, failure_reason, completed_at',
          )
          .eq('flat_id', flatId)
          .order('billing_month', ascending: false);

      final runs = <MonthlyClosingRun>[];
      for (final raw in rows) {
        final parsed =
            MonthlyClosingRun.fromJson(Map<String, dynamic>.from(raw));
        if (parsed.isFailure) return Failure(parsed.failureOrNull!);
        runs.add(parsed.valueOrNull!);
      }
      return Success<List<MonthlyClosingRun>>(runs);
    } catch (e, st) {
      return Failure<List<MonthlyClosingRun>>(
        SupabaseErrorMapper.map(e, st, context: 'listClosingRunsForFlat'),
      );
    }
  }

  @override
  Future<Result<MonthlyClosingRun>> closeFlatMonth({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<MonthlyClosingRun>(
        NetworkError(
          userMessage:
              'Closing a monthly statement requires an internet connection.',
          developerMessage: 'Online-only RPC: SupabaseClient is null',
        ),
      );
    }
    try {
      final raw = await client.rpc(
        'close_flat_month',
        params: {
          'p_flat_id': flatId,
          'p_billing_month': billingMonth.value,
        },
      );
      final map = raw is List
          ? Map<String, dynamic>.from(raw.first as Map)
          : Map<String, dynamic>.from(raw as Map);
      return MonthlyClosingRun.fromJson(map);
    } catch (e, st) {
      return Failure<MonthlyClosingRun>(
        SupabaseErrorMapper.map(e, st, context: 'closeFlatMonth'),
      );
    }
  }

  Future<void> _cacheStatements(
    String flatId,
    List<MonthlyStatement> statements,
  ) async {
    final db = _db;
    if (db == null) return;
    final now = DateTime.now().toUtc();
    await db.transaction(() async {
      await (db.delete(db.cachedMonthlyStatements)
            ..where((t) => t.flatId.equals(flatId)))
          .go();
      for (final s in statements) {
        await db.into(db.cachedMonthlyStatements).insertOnConflictUpdate(
              CachedMonthlyStatementsCompanion.insert(
                id: s.id,
                flatId: s.flatId,
                billingMonth: s.billingMonth.value,
                periodStartAt: s.periodStartAt,
                periodEndAt: s.periodEndAt,
                status: s.status.dbValue,
                generatedAt: s.generatedAt,
                generatedBy: s.generatedBy,
                finalizedAt: drift.Value(s.finalizedAt),
                finalizedBy: drift.Value(s.finalizedBy),
                totalExpensePaise: s.totalExpensePaise,
                totalCreditsPaise: s.totalCreditsPaise,
                totalDebitsPaise: s.totalDebitsPaise,
                totalCompletedSettlementPaise: s.totalCompletedSettlementPaise,
                totalPendingSettlementPaise: s.totalPendingSettlementPaise,
                totalCancelledSettlementPaise: s.totalCancelledSettlementPaise,
                closingNetBalancePaise: s.closingNetBalancePaise,
                cachedAt: now,
              ),
            );
      }
    });
  }

  Future<Result<List<MonthlyStatement>>> _readCachedStatements(
    String flatId,
  ) async {
    final db = _db;
    if (db == null) {
      return const Success<List<MonthlyStatement>>(<MonthlyStatement>[]);
    }
    final rows = await (db.select(db.cachedMonthlyStatements)
          ..where((t) => t.flatId.equals(flatId))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.billingMonth)]))
        .get();

    final list = <MonthlyStatement>[];
    for (final r in rows) {
      final monthRes = BillingMonth.parse(r.billingMonth);
      final statusRes = StatementStatus.fromDbValue(r.status);
      if (monthRes.isFailure || statusRes.isFailure) continue;
      list.add(
        MonthlyStatement(
          id: r.id,
          flatId: r.flatId,
          billingMonth: monthRes.valueOrNull!,
          periodStartAt: r.periodStartAt,
          periodEndAt: r.periodEndAt,
          status: statusRes.valueOrNull!,
          generatedAt: r.generatedAt,
          generatedBy: r.generatedBy,
          finalizedAt: r.finalizedAt,
          finalizedBy: r.finalizedBy,
          totalExpensePaise: r.totalExpensePaise,
          totalCreditsPaise: r.totalCreditsPaise,
          totalDebitsPaise: r.totalDebitsPaise,
          totalCompletedSettlementPaise: r.totalCompletedSettlementPaise,
          totalPendingSettlementPaise: r.totalPendingSettlementPaise,
          totalCancelledSettlementPaise: r.totalCancelledSettlementPaise,
          closingNetBalancePaise: r.closingNetBalancePaise,
        ),
      );
    }
    return Success<List<MonthlyStatement>>(list);
  }
}
