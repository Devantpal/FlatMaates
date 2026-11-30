import 'dart:async';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/statements/data/statement_deliveries_repository.dart';
import 'package:flatmaates/features/statements/domain/statement_delivery.dart';
import 'package:flatmaates/features/statements/presentation/statement_deliveries_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockEmailDeliveriesRepo implements StatementDeliveriesRepository {
  final List<StatementDelivery> history = [];
  Completer<void>? gate;
  int nextHttpStatus = 200;
  String? nextErrorCode;
  bool simulateTimeout = false;
  bool simulateMalformed = false;

  @override
  Future<Result<List<StatementDelivery>>> getHistory(String statementId) async =>
      Success<List<StatementDelivery>>(
        history.where((d) => d.statementId == statementId).toList(),
      );

  @override
  Future<Result<StatementDelivery>> sendEmail({
    required String statementId,
    required String recipientEmail,
    String? idempotencyKey,
  }) async {
    if (gate != null) await gate!.future;

    final now = DateTime.utc(2026, 12, 1, 10, history.length + 1);
    if (simulateTimeout) {
      history.insert(
        0,
        StatementDelivery(
          id: 'del-${history.length + 1}',
          statementId: statementId,
          flatId: 'flat-1',
          memberId: 'm-1',
          channel: StatementDeliveryChannel.email,
          status: StatementDeliveryStatus.failed,
          recipient: recipientEmail,
          failureCode: 'NETWORK_ERROR',
          failureMessage: 'Request timed out',
          attemptedAt: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
      return const Failure<StatementDelivery>(
        NetworkError(
          userMessage: 'Network timeout communicating with email provider.',
          developerMessage: 'timeout',
        ),
      );
    }

    if (simulateMalformed) {
      return const Failure<StatementDelivery>(
        UnknownError(
          userMessage: 'Unexpected response from statement email service.',
          developerMessage: 'Malformed Edge Function response payload',
        ),
      );
    }

    if (nextHttpStatus != 200) {
      history.insert(
        0,
        StatementDelivery(
          id: 'del-${history.length + 1}',
          statementId: statementId,
          flatId: 'flat-1',
          memberId: 'm-1',
          channel: StatementDeliveryChannel.email,
          status: StatementDeliveryStatus.failed,
          recipient: recipientEmail,
          failureCode: nextErrorCode ?? 'PROVIDER_ERROR',
          failureMessage: 'HTTP $nextHttpStatus',
          attemptedAt: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
      if (nextHttpStatus == 401 || nextHttpStatus == 403) {
        return Failure<StatementDelivery>(
          AuthorizationError(
            userMessage: 'Not authorized to email this statement.',
            developerMessage: 'HTTP $nextHttpStatus',
          ),
        );
      }
      if (nextHttpStatus == 429) {
        return const Failure<StatementDelivery>(
          ValidationError(
            userMessage: 'Rate limited. Please wait before sending again.',
            developerMessage: 'HTTP 429',
          ),
        );
      }
      return Failure<StatementDelivery>(
        UnknownError(
          userMessage: 'Unable to send statement email.',
          developerMessage: 'HTTP $nextHttpStatus',
        ),
      );
    }

    final sent = StatementDelivery(
      id: 'del-${history.length + 1}',
      statementId: statementId,
      flatId: 'flat-1',
      memberId: 'm-1',
      channel: StatementDeliveryChannel.email,
      status: StatementDeliveryStatus.sent,
      recipient: recipientEmail,
      subject: 'FlatMaates - November 2026 Monthly Financial Statement',
      externalReference: 're_12345',
      attemptedAt: now,
      deliveredAt: now,
      createdAt: now,
      updatedAt: now,
    );
    history.insert(0, sent);
    return Success<StatementDelivery>(sent);
  }

  @override
  Future<Result<String>> createAttempt({
    required String statementId,
    required StatementDeliveryChannel channel,
    String? recipient,
    String? subject,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<StatementDelivery>> markShared(String deliveryId) =>
      throw UnimplementedError();

  @override
  Future<Result<StatementDelivery>> markSent({
    required String deliveryId,
    String? externalReference,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<StatementDelivery>> markFailed({
    required String deliveryId,
    String? failureCode,
    required String failureMessage,
  }) =>
      throw UnimplementedError();
}

void main() {
  group('StatementDeliveriesController.sendStatementEmail', () {
    test('rejects missing or invalid recipient email before calling repository', () async {
      final repo = _MockEmailDeliveriesRepo();
      final container = ProviderContainer(
        overrides: [statementDeliveriesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(statementDeliveriesControllerProvider.notifier);
      final resEmpty = await ctrl.sendStatementEmail(
        statementId: 'stmt-1',
        recipientEmail: '',
      );
      expect(resEmpty, isNull);
      expect(
        container.read(statementDeliveriesControllerProvider).emailStatus,
        EmailDeliveryStatus.failure,
      );
      expect(
        container.read(statementDeliveriesControllerProvider).failure,
        isA<ValidationError>(),
      );
    });

    test('handles success and maps 400/401/403/429/500/timeout/malformed responses', () async {
      final repo = _MockEmailDeliveriesRepo();
      final container = ProviderContainer(
        overrides: [statementDeliveriesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(statementDeliveriesControllerProvider.notifier);

      // 200 -> SENT
      final sent = await ctrl.sendStatementEmail(
        statementId: 'stmt-1',
        recipientEmail: 'user@flatmaates.test',
      );
      expect(sent, isNotNull);
      expect(sent!.status, StatementDeliveryStatus.sent);
      expect(sent.externalReference, 're_12345');
      expect(
        container.read(statementDeliveriesControllerProvider).emailNotice,
        'Statement email accepted for sending.',
      );

      // 400, 401, 403, 429, 500
      for (final code in [400, 401, 403, 429, 500]) {
        repo.nextHttpStatus = code;
        final res = await ctrl.sendStatementEmail(
          statementId: 'stmt-1',
          recipientEmail: 'user@flatmaates.test',
        );
        expect(res, isNull);
        expect(
          container.read(statementDeliveriesControllerProvider).emailStatus,
          EmailDeliveryStatus.failure,
        );
      }

      // Timeout
      repo
        ..nextHttpStatus = 200
        ..simulateTimeout = true;
      expect(
        await ctrl.sendStatementEmail(
          statementId: 'stmt-1',
          recipientEmail: 'user@flatmaates.test',
        ),
        isNull,
      );
      expect(
        container.read(statementDeliveriesControllerProvider).failure,
        isA<NetworkError>(),
      );

      // Malformed
      repo
        ..simulateTimeout = false
        ..simulateMalformed = true;
      expect(
        await ctrl.sendStatementEmail(
          statementId: 'stmt-1',
          recipientEmail: 'user@flatmaates.test',
        ),
        isNull,
      );
    });

    test('retry preserves FAILED attempt #1 and SENT attempt #2, and blocks duplicate concurrent sends', () async {
      final repo = _MockEmailDeliveriesRepo();
      final container = ProviderContainer(
        overrides: [statementDeliveriesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(statementDeliveriesControllerProvider.notifier);

      // Attempt #1 fails (500)
      repo.nextHttpStatus = 500;
      await ctrl.sendStatementEmail(
        statementId: 'stmt-1',
        recipientEmail: 'user@flatmaates.test',
      );
      expect(repo.history.length, 1);
      expect(repo.history.first.status, StatementDeliveryStatus.failed);

      // Attempt #2 succeeds (200) -> both remain
      repo.nextHttpStatus = 200;
      final gate = Completer<void>();
      repo.gate = gate;

      final firstSend = ctrl.sendStatementEmail(
        statementId: 'stmt-1',
        recipientEmail: 'user@flatmaates.test',
      );
      await Future<void>.delayed(Duration.zero);

      // Duplicate concurrent send blocked
      final dupSend = await ctrl.sendStatementEmail(
        statementId: 'stmt-1',
        recipientEmail: 'user@flatmaates.test',
      );
      expect(dupSend, isNull);

      gate.complete();
      final res = await firstSend;
      expect(res, isNotNull);
      expect(repo.history.length, 2);
      expect(repo.history[0].status, StatementDeliveryStatus.sent);
      expect(repo.history[1].status, StatementDeliveryStatus.failed);
    });
  });
}
