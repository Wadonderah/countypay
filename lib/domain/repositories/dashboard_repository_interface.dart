import '../entities/dashboard_summary.dart';

/// Dashboard repository interface
/// Defines contract for dashboard data operations
abstract class DashboardRepositoryInterface {
  /// Get dashboard summary for current user's scope
  /// Officers see their own data, Supervisors see ward data, CFOs see county data
  Future<DashboardSummary> getDashboardSummary({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Get revenue chart data
  Future<List<DailyRevenue>> getRevenueChartData({
    String? wardId,
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Get revenue by service breakdown
  Future<List<RevenueByService>> getRevenueByService({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Get revenue by ward breakdown (for supervisors and CFOs)
  Future<List<RevenueByWard>> getRevenueByWard({
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Stream dashboard updates in real-time
  Stream<DashboardSummary> watchDashboardSummary({String? wardId});
}

// Made with Bob
