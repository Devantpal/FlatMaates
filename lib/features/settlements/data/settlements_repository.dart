import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import '../../payments/domain/payment_event_models.dart';
import '../domain/settlement_models.dart';

/// Repository contract for managing member-to-member settlements (Phase 4.2).
abstract interface class SettlementsRepository {
  Future<Result<List<Settlement>>> getFlatSettlements(String flatId);

  Future<Result<Settlement>> createSettlement({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
    PaymentMethod paymentMethod = PaymentMethod.upi,
    String? reference,
    String? note,
  });

  Future<Result<Settlement>> completeSettlement({
    required String settlementId,
    PaymentMethod? paymentMethod,
    String? reference,
  });

  Future<Result<Settlement>> cancelSettlement(String settlementId);
}
