import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import 'payment_event_models.dart';

/// Repository contract for normalized payment events (Phase 3.3).
abstract interface class PaymentEventsRepository {
  Future<Result<List<PaymentEvent>>> getFlatPaymentEvents(String flatId);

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
  });

  Future<Result<PaymentEvent>> linkToBillInstance({
    required String eventId,
    required String billInstanceId,
  });

  Future<Result<PaymentEvent>> rejectEvent(String eventId);

  Future<Result<PaymentEvent>> markDuplicate(String eventId);
}
