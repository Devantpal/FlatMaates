import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/payments/domain/payment_event_models.dart';
import 'package:flatmaates/features/payments/domain/payment_events_repository.dart';
import 'package:flatmaates/features/payments/presentation/payment_events_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePaymentEventsRepo implements PaymentEventsRepository {
  final List<PaymentEvent> _events = [];

  @override
  Future<Result<List<PaymentEvent>>> getFlatPaymentEvents(String flatId) async =>
      Success<List<PaymentEvent>>(
        _events.where((e) => e.flatId == flatId).toList(),
      );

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

    if (referenceHash != null &&
        _events.any((e) =>
            e.flatId == flatId &&
            e.referenceHash == referenceHash &&
            !e.status.isTerminal)) {
      return const Failure<PaymentEvent>(
        ConflictError(developerMessage: 'Duplicate reference_hash'),
      );
    }

    final now = DateTime.utc(2026, 11, 28);
    final ev = PaymentEvent(
      id: 'pe-${_events.length + 1}',
      flatId: flatId,
      billInstanceId: billInstanceId,
      amount: amount,
      occurredAt: occurredAt,
      detectedAt: now,
      paymentMethod: paymentMethod,
      source: source,
      reference: reference,
      referenceHash: referenceHash,
      status: status,
      createdBy: 'u1',
      createdAt: now,
      updatedAt: now,
    );
    _events.add(ev);
    return Success<PaymentEvent>(ev);
  }

  @override
  Future<Result<PaymentEvent>> linkToBillInstance({
    required String eventId,
    required String billInstanceId,
  }) =>
      _transition(eventId, PaymentEventStatus.linked, billInstanceId: billInstanceId);

  @override
  Future<Result<PaymentEvent>> rejectEvent(String eventId) =>
      _transition(eventId, PaymentEventStatus.rejected);

  @override
  Future<Result<PaymentEvent>> markDuplicate(String eventId) =>
      _transition(eventId, PaymentEventStatus.duplicate);

  Future<Result<PaymentEvent>> _transition(
    String eventId,
    PaymentEventStatus to, {
    String? billInstanceId,
  }) async {
    final idx = _events.indexWhere((e) => e.id == eventId);
    if (idx == -1) {
      return const Failure<PaymentEvent>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _events[idx];
    final check = PaymentEventValidators.validateTransition(
      from: old.status,
      to: to,
      billInstanceId: billInstanceId ?? old.billInstanceId,
    );
    if (check.isFailure) return Failure<PaymentEvent>(check.failureOrNull!);

    final updated = PaymentEvent(
      id: old.id,
      flatId: old.flatId,
      billInstanceId: billInstanceId ?? old.billInstanceId,
      amount: old.amount,
      occurredAt: old.occurredAt,
      detectedAt: old.detectedAt,
      paymentMethod: old.paymentMethod,
      source: old.source,
      reference: old.reference,
      referenceHash: old.referenceHash,
      status: to,
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 28),
    );
    _events[idx] = updated;
    return Success<PaymentEvent>(updated);
  }
}

void main() {
  group('PaymentEvent enums & validators', () {
    test('parses valid and invalid DB enum values', () {
      expect(PaymentMethod.fromDbValue('UPI').valueOrNull, PaymentMethod.upi);
      expect(PaymentMethod.fromDbValue('BANK_TRANSFER').valueOrNull, PaymentMethod.bankTransfer);
      expect(PaymentMethod.fromDbValue('CRYPTO').isFailure, isTrue);

      expect(PaymentSource.fromDbValue('MANUAL').valueOrNull, PaymentSource.manual);
      expect(PaymentSource.fromDbValue('SMS').valueOrNull, PaymentSource.sms);
      expect(PaymentSource.fromDbValue('FOO').isFailure, isTrue);

      expect(PaymentEventStatus.fromDbValue('DETECTED').valueOrNull, PaymentEventStatus.detected);
      expect(PaymentEventStatus.fromDbValue('LINKED').valueOrNull, PaymentEventStatus.linked);
      expect(PaymentEventStatus.fromDbValue('APPROVED').isFailure, isTrue);
    });

    test('validates amount, timestamps, reference, and status transitions', () {
      final now = DateTime.utc(2026, 11, 28, 12);
      expect(
        PaymentEventValidators.validateCreate(
          amount: Money.zero,
          occurredAt: now,
          status: PaymentEventStatus.detected,
        ).isFailure,
        isTrue,
      );
      expect(
        PaymentEventValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          occurredAt: now.add(const Duration(hours: 1)),
          detectedAt: now,
          status: PaymentEventStatus.detected,
        ).isFailure,
        isTrue,
      );
      expect(
        PaymentEventValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          occurredAt: now,
          status: PaymentEventStatus.linked,
          billInstanceId: null,
        ).isFailure,
        isTrue,
      );
      expect(
        PaymentEventValidators.validateTransition(
          from: PaymentEventStatus.rejected,
          to: PaymentEventStatus.detected,
        ).isFailure,
        isTrue,
      );
      expect(
        PaymentEventValidators.validateTransition(
          from: PaymentEventStatus.linked,
          to: PaymentEventStatus.detected,
        ).isFailure,
        isTrue,
      );
    });
  });

  group('PaymentEventsController', () {
    test('creates, deduplicates, links, and rejects payment events', () async {
      final repo = _FakePaymentEventsRepo();
      final container = ProviderContainer(
        overrides: [paymentEventsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(paymentEventsControllerProvider.notifier);
      final now = DateTime.utc(2026, 11, 28, 10);

      final created = await ctrl.createEvent(
        flatId: 'flat-1',
        amount: Money.fromRupees(1200),
        occurredAt: now,
        paymentMethod: PaymentMethod.upi,
        source: PaymentSource.manual,
        reference: 'UTR999',
        referenceHash: 'hash_1234567890abcdef',
      );
      expect(created, isNotNull);
      expect(created!.status, PaymentEventStatus.detected);

      // Duplicate reference_hash fails
      final dup = await ctrl.createEvent(
        flatId: 'flat-1',
        amount: Money.fromRupees(1200),
        occurredAt: now,
        paymentMethod: PaymentMethod.upi,
        source: PaymentSource.manual,
        referenceHash: 'hash_1234567890abcdef',
      );
      expect(dup, isNull);
      expect(container.read(paymentEventsControllerProvider).failure, isA<ConflictError>());

      // Link to bill instance
      final linked = await ctrl.linkToBillInstance(
        flatId: 'flat-1',
        eventId: created.id,
        billInstanceId: 'inst-1',
      );
      expect(linked, isTrue);

      final list = await container.read(flatPaymentEventsProvider('flat-1').future);
      expect(list.single.status, PaymentEventStatus.linked);
      expect(list.single.billInstanceId, 'inst-1');
    });
  });
}
