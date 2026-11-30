import '../../../core/result/result.dart';
import '../domain/statement_delivery.dart';

abstract interface class StatementDeliveriesRepository {
  Future<Result<List<StatementDelivery>>> getHistory(String statementId);

  Future<Result<String>> createAttempt({
    required String statementId,
    required StatementDeliveryChannel channel,
    String? recipient,
    String? subject,
  });

  Future<Result<StatementDelivery>> markShared(String deliveryId);

  Future<Result<StatementDelivery>> markSent({
    required String deliveryId,
    String? externalReference,
  });

  Future<Result<StatementDelivery>> markFailed({
    required String deliveryId,
    String? failureCode,
    required String failureMessage,
  });

  /// Invokes the `send-statement-email` Edge Function for a FINALIZED statement.
  Future<Result<StatementDelivery>> sendEmail({
    required String statementId,
    required String recipientEmail,
    String? idempotencyKey,
  });
}
