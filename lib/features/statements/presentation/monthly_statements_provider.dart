import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../members/domain/membership_models.dart';
import '../data/monthly_statements_repository.dart';
import '../data/supabase_monthly_statements_repository.dart';
import '../domain/canonical_statement_dto.dart';
import '../domain/monthly_closing_run.dart';
import '../domain/monthly_statement_models.dart';
import '../domain/statement_delivery.dart';
import '../export/monthly_statement_pdf_generator.dart';
import '../export/statement_share_service.dart';
import 'statement_deliveries_provider.dart';

final monthlyStatementsRepositoryProvider =
    Provider<MonthlyStatementsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseMonthlyStatementsRepository(client, db);
});

final flatStatementsProvider =
    FutureProvider.family<List<MonthlyStatement>, String>((ref, flatId) async {
  final res = await ref
      .watch(monthlyStatementsRepositoryProvider)
      .listStatementsForFlat(flatId);
  return res.fold(
    onSuccess: (items) => items,
    onFailure: (failure) => throw failure,
  );
});

final flatClosingRunsProvider =
    FutureProvider.family<List<MonthlyClosingRun>, String>((ref, flatId) async {
  final res = await ref
      .watch(monthlyStatementsRepositoryProvider)
      .listClosingRunsForFlat(flatId);
  return res.fold(
    onSuccess: (items) => items,
    onFailure: (failure) => throw failure,
  );
});

final monthlyStatementDetailProvider = FutureProvider.family<
    MonthlyStatementDetail?, ({String flatId, BillingMonth month})>(
  (ref, args) async {
    final res = await ref
        .watch(monthlyStatementsRepositoryProvider)
        .getStatementDetail(flatId: args.flatId, billingMonth: args.month);
    return res.fold(
      onSuccess: (detail) => detail,
      onFailure: (failure) => throw failure,
    );
  },
);

final monthlyStatementPdfGeneratorProvider =
    Provider<MonthlyStatementPdfGenerator>(
  (ref) => const MonthlyStatementPdfGenerator(),
);

final statementShareServiceProvider = Provider<StatementShareService>(
  (ref) => StatementShareService(),
);

class MonthlyStatementsActionState {
  const MonthlyStatementsActionState({
    this.isSubmitting = false,
    this.isExporting = false,
    this.failure,
  });

  final bool isSubmitting;
  final bool isExporting;
  final AppFailure? failure;
}

final monthlyStatementsControllerProvider =
    NotifierProvider<MonthlyStatementsController, MonthlyStatementsActionState>(
  MonthlyStatementsController.new,
);

class MonthlyStatementsController extends Notifier<MonthlyStatementsActionState> {
  @override
  MonthlyStatementsActionState build() => const MonthlyStatementsActionState();

  Future<MonthlyStatement?> generateStatement({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    state = const MonthlyStatementsActionState(isSubmitting: true);
    final res = await ref
        .read(monthlyStatementsRepositoryProvider)
        .generateStatement(flatId: flatId, billingMonth: billingMonth);
    return res.fold(
      onSuccess: (statement) {
        state = const MonthlyStatementsActionState();
        ref.invalidate(flatStatementsProvider(flatId));
        ref.invalidate(
          monthlyStatementDetailProvider((flatId: flatId, month: billingMonth)),
        );
        return statement;
      },
      onFailure: (failure) {
        state = MonthlyStatementsActionState(failure: failure);
        return null;
      },
    );
  }

  Future<MonthlyStatement?> finalizeStatement({
    required String flatId,
    required BillingMonth billingMonth,
    required String statementId,
  }) async {
    state = const MonthlyStatementsActionState(isSubmitting: true);
    final res = await ref
        .read(monthlyStatementsRepositoryProvider)
        .finalizeStatement(statementId: statementId);
    return res.fold(
      onSuccess: (statement) {
        state = const MonthlyStatementsActionState();
        ref.invalidate(flatStatementsProvider(flatId));
        ref.invalidate(
          monthlyStatementDetailProvider((flatId: flatId, month: billingMonth)),
        );
        return statement;
      },
      onFailure: (failure) {
        state = MonthlyStatementsActionState(failure: failure);
        return null;
      },
    );
  }

  Future<MonthlyClosingRun?> closeMonth({
    required String flatId,
    required BillingMonth billingMonth,
  }) async {
    if (state.isSubmitting) return null;

    state = const MonthlyStatementsActionState(isSubmitting: true);
    final res = await ref
        .read(monthlyStatementsRepositoryProvider)
        .closeFlatMonth(flatId: flatId, billingMonth: billingMonth);

    return res.fold(
      onSuccess: (run) {
        ref.invalidate(flatStatementsProvider(flatId));
        ref.invalidate(
          monthlyStatementDetailProvider((flatId: flatId, month: billingMonth)),
        );
        ref.invalidate(flatClosingRunsProvider(flatId));

        if (run.status.isFailed) {
          state = MonthlyStatementsActionState(
            failure: ValidationError(
              userMessage: run.failureReason ?? 'Reconciliation check failed.',
              developerMessage: 'closeFlatMonth returned FAILED',
            ),
          );
          return run;
        }
        state = const MonthlyStatementsActionState();
        return run;
      },
      onFailure: (failure) {
        state = MonthlyStatementsActionState(failure: failure);
        return null;
      },
    );
  }

  Future<bool> exportAndShareStatement({
    required MonthlyStatementDetail detail,
    required String flatName,
    required List<FlatMember> members,
    required FlatMember? actorMember,
  }) async {
    if (state.isExporting) return false;

    state = const MonthlyStatementsActionState(isExporting: true);

    final dtoRes = CanonicalStatementDto.fromFinalizedDetail(
      detail: detail,
      flatName: flatName,
      members: members,
      actorMember: actorMember,
    );
    if (dtoRes.isFailure) {
      state = MonthlyStatementsActionState(failure: dtoRes.failureOrNull);
      return false;
    }

    final dto = dtoRes.valueOrNull!;
    final subject =
        'FlatMaates Statement — ${StatementFormatters.formatMonthYear(dto.billingMonth)}';
    final deliveriesRepo = ref.read(statementDeliveriesRepositoryProvider);
    String? deliveryId;

    try {
      final attemptRes = await deliveriesRepo.createAttempt(
        statementId: dto.statementId,
        channel: StatementDeliveryChannel.share,
        subject: subject,
      );
      if (attemptRes.isSuccess) {
        deliveryId = attemptRes.valueOrNull;
        ref.invalidate(statementDeliveriesProvider(dto.statementId));
      }

      final pdfBytes = await ref
          .read(monthlyStatementPdfGeneratorProvider)
          .generate(dto);
      final shareRes = await ref.read(statementShareServiceProvider).sharePdf(
            pdfBytes: pdfBytes,
            fileName:
                'flatmaates_statement_${dto.billingMonth.value}_${dto.statementId.substring(0, dto.statementId.length >= 8 ? 8 : dto.statementId.length)}.pdf',
            subject: subject,
            text:
                'Monthly financial statement for ${dto.flatName} (${StatementFormatters.formatMonthYear(dto.billingMonth)}).',
          );
      final ok = await shareRes.fold<Future<bool>>(
        onSuccess: (_) async {
          if (deliveryId != null) {
            await deliveriesRepo.markShared(deliveryId);
            ref.invalidate(statementDeliveriesProvider(dto.statementId));
          }
          state = const MonthlyStatementsActionState();
          return true;
        },
        onFailure: (failure) async {
          if (deliveryId != null) {
            await deliveriesRepo.markFailed(
              deliveryId: deliveryId,
              failureCode: 'SHARE_FAILED',
              failureMessage: failure.userMessage,
            );
            ref.invalidate(statementDeliveriesProvider(dto.statementId));
          }
          state = MonthlyStatementsActionState(failure: failure);
          return false;
        },
      );
      return ok;
    } catch (e) {
      if (deliveryId != null) {
        await deliveriesRepo.markFailed(
          deliveryId: deliveryId,
          failureCode: 'EXPORT_ERROR',
          failureMessage: 'Unable to export statement PDF.',
        );
        ref.invalidate(statementDeliveriesProvider(dto.statementId));
      }
      state = MonthlyStatementsActionState(
        failure: UnknownError(
          userMessage: 'Unable to export statement PDF.',
          developerMessage: e.toString(),
        ),
      );
      return false;
    }
  }
}
