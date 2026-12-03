import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/dashboard_repository_interface.dart';
import '../../../domain/entities/dashboard_summary.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepositoryInterface _dashboardRepository;
  StreamSubscription<DashboardSummary>? _dashboardSubscription;

  DashboardCubit({required DashboardRepositoryInterface dashboardRepository})
    : _dashboardRepository = dashboardRepository,
      super(const DashboardInitial());

  @override
  Future<void> close() {
    _dashboardSubscription?.cancel();
    return super.close();
  }

  /// Load dashboard summary
  Future<void> loadDashboard({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      emit(const DashboardLoading());

      final summary = await _dashboardRepository.getDashboardSummary(
        wardId: wardId,
        startDate: startDate,
        endDate: endDate,
      );

      emit(DashboardLoaded(summary: summary, lastUpdated: DateTime.now()));
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }

  /// Refresh dashboard data
  Future<void> refreshDashboard({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final currentState = state;
      if (currentState is DashboardLoaded) {
        emit(DashboardRefreshing(currentState.summary));
      } else {
        emit(const DashboardLoading());
      }

      final summary = await _dashboardRepository.getDashboardSummary(
        wardId: wardId,
        startDate: startDate,
        endDate: endDate,
      );

      emit(DashboardLoaded(summary: summary, lastUpdated: DateTime.now()));
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }

  /// Get revenue chart data for a specific period
  Future<List<DailyRevenue>> getRevenueChartData({
    String? wardId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      return await _dashboardRepository.getRevenueChartData(
        wardId: wardId,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      emit(DashboardError(e.toString()));
      return [];
    }
  }

  /// Get revenue breakdown by service
  Future<List<RevenueByService>> getRevenueByService({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      return await _dashboardRepository.getRevenueByService(
        wardId: wardId,
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      emit(DashboardError(e.toString()));
      return [];
    }
  }

  /// Get revenue breakdown by ward (for supervisors and CFOs)
  Future<List<RevenueByWard>> getRevenueByWard({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      return await _dashboardRepository.getRevenueByWard(
        startDate: startDate,
        endDate: endDate,
      );
    } catch (e) {
      emit(DashboardError(e.toString()));
      return [];
    }
  }

  /// Watch dashboard updates in real-time
  void watchDashboard({String? wardId}) {
    _dashboardSubscription?.cancel();
    _dashboardSubscription = _dashboardRepository
        .watchDashboardSummary(wardId: wardId)
        .listen(
          (summary) {
            emit(
              DashboardLoaded(summary: summary, lastUpdated: DateTime.now()),
            );
          },
          onError: (error) {
            emit(DashboardError(error.toString()));
          },
        );
  }

  /// Stop watching dashboard updates
  void stopWatching() {
    _dashboardSubscription?.cancel();
  }

  /// Load dashboard for today
  Future<void> loadTodayDashboard({String? wardId}) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    await loadDashboard(
      wardId: wardId,
      startDate: startOfDay,
      endDate: endOfDay,
    );
  }

  /// Load dashboard for this week
  Future<void> loadWeekDashboard({String? wardId}) async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startDate = DateTime(
      startOfWeek.year,
      startOfWeek.month,
      startOfWeek.day,
    );

    await loadDashboard(wardId: wardId, startDate: startDate, endDate: now);
  }

  /// Load dashboard for this month
  Future<void> loadMonthDashboard({String? wardId}) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);

    await loadDashboard(wardId: wardId, startDate: startOfMonth, endDate: now);
  }

  /// Load dashboard for custom date range
  Future<void> loadCustomDashboard({
    String? wardId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await loadDashboard(wardId: wardId, startDate: startDate, endDate: endDate);
  }
}

// Made with Bob
