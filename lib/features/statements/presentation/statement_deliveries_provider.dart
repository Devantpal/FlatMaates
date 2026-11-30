import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/statement_deliveries_repository.dart';
import '../data/supabase_statement_deliveries_repository.dart';
import '../domain/statement_delivery.dart';

final statementDeliveriesRepositoryProvider =
    Provider<StatementDeliveriesRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseStatementDeliveriesRepository(client, db);
});

final statementDeliveriesProvider =
    FutureProvider.family<List<StatementDelivery>, String>(
  (ref, statementId) async {
    final res = await ref
        .watch(statementDeliveriesRepositoryProvider)
        .getHistory(statementId);
    return res.fold(
      onSuccess: (items) => items,
      onFailure: (failure) => throw failure,
    );
  },
);

enum EmailDeliveryStatus { idle, sending, success, failure }

class StatementDeliveriesActionState {
  const StatementDeliveriesActionState({
    this.isSubmitting = false,
    this.emailStatus = EmailDeliveryStatus.idle,
    this.emailNotice,
    this.failure,
  });

  final bool isSubmitting;
  final EmailDeliveryStatus emailStatus;
  final String? emailNotice;
  final AppFailure? failure;

  bool get isSendingEmail => emailStatus == EmailDeliveryStatus.sending;
}

final statementDeliveriesControllerProvider = NotifierProvider<
    StatementDeliveriesController, StatementDeliveriesActionState>(
  StatementDeliveriesController.new,
);

class StatementDeliveriesController
    extends Notifier<StatementDeliveriesActionState> {
  @override
  StatementDeliveriesActionState build() =>
      const StatementDeliveriesActionState();

  Future<String?> createAttempt({
    required String statementId,
    required StatementDeliveryChannel channel,
    String? recipient,
    String? subject,
  }) async {
    state = const StatementDeliveriesActionState(isSubmitting: true);
    final res = await ref
        .read(statementDeliveriesRepositoryProvider)
        .createAttempt(
          statementId: statementId,
          channel: channel,
          recipient: recipient,
          subject: subject,
        );
    return res.fold(
      onSuccess: (id) {
        state = const StatementDeliveriesActionState();
        ref.invalidate(statementDeliveriesProvider(statementId));
        return id;
      },
      onFailure: (failure) {
        state = StatementDeliveriesActionState(failure: failure);
        return null;
      },
    );
  }

  Future<StatementDelivery?> markShared({
    required String statementId,
    required String deliveryId,
  }) async {
    state = const StatementDeliveriesActionState(isSubmitting: true);
    final res = await ref
        .read(statementDeliveriesRepositoryProvider)
        .markShared(deliveryId);
    return res.fold(
      onSuccess: (updated) {
        state = const StatementDeliveriesActionState();
        ref.invalidate(statementDeliveriesProvider(statementId));
        return updated;
      },
      onFailure: (failure) {
        state = StatementDeliveriesActionState(failure: failure);
        return null;
      },
    );
  }

  Future<StatementDelivery?> markSent({
    required String statementId,
    required String deliveryId,
    String? externalReference,
  }) async {
    state = const StatementDeliveriesActionState(isSubmitting: true);
    final res = await ref
        .read(statementDeliveriesRepositoryProvider)
        .markSent(deliveryId: deliveryId, externalReference: externalReference);
    return res.fold(
      onSuccess: (updated) {
        state = const StatementDeliveriesActionState();
        ref.invalidate(statementDeliveriesProvider(statementId));
        return updated;
      },
      onFailure: (failure) {
        state = StatementDeliveriesActionState(failure: failure);
        return null;
      },
    );
  }

  Future<StatementDelivery?> markFailed({
    required String statementId,
    required String deliveryId,
    String? failureCode,
    required String failureMessage,
  }) async {
    state = const StatementDeliveriesActionState(isSubmitting: true);
    final res = await ref
        .read(statementDeliveriesRepositoryProvider)
        .markFailed(
          deliveryId: deliveryId,
          failureCode: failureCode,
          failureMessage: failureMessage,
        );
    return res.fold(
      onSuccess: (updated) {
        state = const StatementDeliveriesActionState();
        ref.invalidate(statementDeliveriesProvider(statementId));
        return updated;
      },
      onFailure: (failure) {
        state = StatementDeliveriesActionState(failure: failure);
        return null;
      },
    );
  }

  Future<StatementDelivery?> sendStatementEmail({
    required String statementId,
    required String recipientEmail,
    String? idempotencyKey,
  }) async {
    if (state.isSendingEmail) return null;

    final trimmedEmail = recipientEmail.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      state = const StatementDeliveriesActionState(
        emailStatus: EmailDeliveryStatus.failure,
        failure: ValidationError(
          userMessage: 'A verified account email is required.',
          developerMessage: 'Invalid or missing recipientEmail',
        ),
      );
      return null;
    }

    state = const StatementDeliveriesActionState(
      emailStatus: EmailDeliveryStatus.sending,
    );

    final res = await ref.read(statementDeliveriesRepositoryProvider).sendEmail(
          statementId: statementId,
          recipientEmail: trimmedEmail,
          idempotencyKey: idempotencyKey,
        );

    return res.fold(
      onSuccess: (delivery) {
        state = const StatementDeliveriesActionState(
          emailStatus: EmailDeliveryStatus.success,
          emailNotice: 'Statement email accepted for sending.',
        );
        ref.invalidate(statementDeliveriesProvider(statementId));
        return delivery;
      },
      onFailure: (failure) {
        state = StatementDeliveriesActionState(
          emailStatus: EmailDeliveryStatus.failure,
          failure: failure,
        );
        ref.invalidate(statementDeliveriesProvider(statementId));
        return null;
      },
    );
  }
}
