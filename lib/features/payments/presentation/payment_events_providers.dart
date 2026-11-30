import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../data/supabase_payment_events_repository.dart';
import '../domain/payment_event_models.dart';
import '../domain/payment_events_repository.dart';

final paymentEventsRepositoryProvider = Provider<PaymentEventsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabasePaymentEventsRepository(client, db);
});

final flatPaymentEventsProvider =
    FutureProvider.family<List<PaymentEvent>, String>((ref, flatId) async {
  final res =
      await ref.watch(paymentEventsRepositoryProvider).getFlatPaymentEvents(flatId);
  return res.fold(
    onSuccess: (events) => events,
    onFailure: (failure) => throw failure,
  );
});

final class PaymentEventsActionState {
  const PaymentEventsActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  PaymentEventsActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return PaymentEventsActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class PaymentEventsController extends Notifier<PaymentEventsActionState> {
  @override
  PaymentEventsActionState build() => const PaymentEventsActionState();

  Future<PaymentEvent?> createEvent({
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
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(paymentEventsRepositoryProvider).createPaymentEvent(
          flatId: flatId,
          billInstanceId: billInstanceId,
          amount: amount,
          occurredAt: occurredAt,
          paymentMethod: paymentMethod,
          source: source,
          reference: reference,
          referenceHash: referenceHash,
          status: status,
        );
    return res.fold(
      onSuccess: (event) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatPaymentEventsProvider(flatId));
        return event;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<bool> linkToBillInstance({
    required String flatId,
    required String eventId,
    required String billInstanceId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(paymentEventsRepositoryProvider).linkToBillInstance(
          eventId: eventId,
          billInstanceId: billInstanceId,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatPaymentEventsProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> rejectEvent({
    required String flatId,
    required String eventId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(paymentEventsRepositoryProvider).rejectEvent(eventId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatPaymentEventsProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> markDuplicate({
    required String flatId,
    required String eventId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(paymentEventsRepositoryProvider).markDuplicate(eventId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatPaymentEventsProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  void clearError() {
    if (state.failure != null) {
      state = state.copyWith(clearFailure: true);
    }
  }
}

final paymentEventsControllerProvider =
    NotifierProvider<PaymentEventsController, PaymentEventsActionState>(
  PaymentEventsController.new,
);
