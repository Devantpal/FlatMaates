import '../../../core/result/result.dart';
import 'flat_dashboard_models.dart';

/// Contract for loading the authoritative Flat Dashboard summary.
abstract interface class FlatDashboardRepository {
  Future<Result<FlatDashboardSummary>> getDashboardSummary(String flatId);
}
