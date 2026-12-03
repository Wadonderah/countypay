import 'dart:async';
import '../../core/network/connectivity_checker.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/repositories/dashboard_repository_interface.dart';
import '../local/dao/sync_queue_dao.dart';
import '../local/dao/transactions_dao.dart';
import '../remote/api_client.dart';
import '../remote/endpoints.dart';
import 'county_scoped_repository.dart';

/// Concrete implementation of [DashboardRepositoryInterface]
class DashboardRepositoryImpl extends CountyScopedRepository
    implements DashboardRepositoryInterface {
  final TransactionsDao _transactionsDao;
  final SyncQueueDao _syncQueueDao;
  final ApiClient _apiClient;
  final ConnectivityChecker _connectivityChecker;

  DashboardRepositoryImpl({
    required TransactionsDao transactionsDao,
    required SyncQueueDao syncQueueDao,
    required ApiClient apiClient,
    required ConnectivityChecker connectivityChecker,
    required String countyId,
  }) : _transactionsDao = transactionsDao,
       _syncQueueDao = syncQueueDao,
       _apiClient = apiClient,
       _connectivityChecker = connectivityChecker,
       super(countyId: countyId);

  @override
  Future<DashboardSummary> getDashboardSummary({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (await _connectivityChecker.checkConnectivity()) {
      try {
        final queryParams = <String, dynamic>{
          'wardId': ?wardId,
          if (startDate != null) 'startDate': startDate.toIso8601String(),
          if (endDate != null) 'endDate': endDate.toIso8601String(),
        };

        final response = await _apiClient.get<Map<String, dynamic>>(
          Endpoints.dashboardSummary,
          queryParameters: queryParams,
        );

        if (response.data != null) {
          return DashboardSummary.fromJson(response.data!);
        }
      } catch (_) {
        // Fallback to local DB calculation on remote failure
      }
    }

    return _calculateLocalDashboardSummary(wardId);
  }

  @override
  Future<List<DailyRevenue>> getRevenueChartData({
    String? wardId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (await _connectivityChecker.checkConnectivity()) {
      try {
        final response = await _apiClient.get<List<dynamic>>(
          Endpoints.revenueChart,
          queryParameters: {
            'wardId': ?wardId,
            'startDate': startDate.toIso8601String(),
            'endDate': endDate.toIso8601String(),
          },
        );

        if (response.data != null) {
          return response.data!
              .map((e) => DailyRevenue.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    final txns = await _transactionsDao.getTransactions(
      wardId: wardId,
      startDate: startDate,
      endDate: endDate,
      status: 'completed',
    );

    final Map<String, double> dailyAmount = {};
    final Map<String, int> dailyCount = {};

    for (final t in txns) {
      final dateKey = t.createdAt.toIso8601String().split('T').first;
      dailyAmount[dateKey] = (dailyAmount[dateKey] ?? 0) + t.amount;
      dailyCount[dateKey] = (dailyCount[dateKey] ?? 0) + 1;
    }

    return dailyAmount.entries.map((entry) {
      return DailyRevenue(
        date: DateTime.parse(entry.key),
        amount: entry.value,
        transactionCount: dailyCount[entry.key] ?? 0,
      );
    }).toList();
  }

  @override
  Future<List<RevenueByService>> getRevenueByService({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (await _connectivityChecker.checkConnectivity()) {
      try {
        final response = await _apiClient.get<List<dynamic>>(
          Endpoints.serviceBreakdown,
          queryParameters: {
            'wardId': ?wardId,
            if (startDate != null) 'startDate': startDate.toIso8601String(),
            if (endDate != null) 'endDate': endDate.toIso8601String(),
          },
        );

        if (response.data != null) {
          return response.data!
              .map((e) => RevenueByService.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    final txns = await _transactionsDao.getTransactions(
      wardId: wardId,
      startDate: startDate,
      endDate: endDate,
      status: 'completed',
    );

    final Map<String, Map<String, dynamic>> serviceData = {};

    for (final t in txns) {
      if (!serviceData.containsKey(t.serviceId)) {
        serviceData[t.serviceId] = {
          'name': t.serviceName,
          'amount': 0.0,
          'count': 0,
        };
      }
      serviceData[t.serviceId]!['amount'] =
          (serviceData[t.serviceId]!['amount'] as double) + t.amount;
      serviceData[t.serviceId]!['count'] =
          (serviceData[t.serviceId]!['count'] as int) + 1;
    }

    return serviceData.entries.map((entry) {
      return RevenueByService(
        serviceId: entry.key,
        serviceName: entry.value['name'] as String,
        amount: entry.value['amount'] as double,
        transactionCount: entry.value['count'] as int,
      );
    }).toList();
  }

  @override
  Future<List<RevenueByWard>> getRevenueByWard({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (await _connectivityChecker.checkConnectivity()) {
      try {
        final response = await _apiClient.get<List<dynamic>>(
          Endpoints.wardPerformance,
          queryParameters: {
            if (startDate != null) 'startDate': startDate.toIso8601String(),
            if (endDate != null) 'endDate': endDate.toIso8601String(),
          },
        );

        if (response.data != null) {
          return response.data!
              .map((e) => RevenueByWard.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    final txns = await _transactionsDao.getTransactions(
      startDate: startDate,
      endDate: endDate,
      status: 'completed',
    );

    final Map<String, Map<String, dynamic>> wardData = {};

    for (final t in txns) {
      if (!wardData.containsKey(t.wardId)) {
        wardData[t.wardId] = {
          'name': 'Ward ${t.wardId}',
          'amount': 0.0,
          'count': 0,
        };
      }
      wardData[t.wardId]!['amount'] =
          (wardData[t.wardId]!['amount'] as double) + t.amount;
      wardData[t.wardId]!['count'] = (wardData[t.wardId]!['count'] as int) + 1;
    }

    return wardData.entries.map((entry) {
      return RevenueByWard(
        wardId: entry.key,
        wardName: entry.value['name'] as String,
        amount: entry.value['amount'] as double,
        transactionCount: entry.value['count'] as int,
      );
    }).toList();
  }

  @override
  Stream<DashboardSummary> watchDashboardSummary({String? wardId}) {
    return _transactionsDao
        .watchTransactions(wardId: wardId)
        .asyncMap((_) => _calculateLocalDashboardSummary(wardId));
  }

  Future<DashboardSummary> _calculateLocalDashboardSummary(
    String? wardId,
  ) async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    final todayRevenue = await _transactionsDao.getTotalRevenue(
      wardId: wardId,
      startDate: todayStart,
    );
    final weekRevenue = await _transactionsDao.getTotalRevenue(
      wardId: wardId,
      startDate: weekStart,
    );
    final monthRevenue = await _transactionsDao.getTotalRevenue(
      wardId: wardId,
      startDate: monthStart,
    );

    final todayTxnCount = await _transactionsDao.getTransactionCount(
      wardId: wardId,
      startDate: todayStart,
    );
    final weekTxnCount = await _transactionsDao.getTransactionCount(
      wardId: wardId,
      startDate: weekStart,
    );
    final monthTxnCount = await _transactionsDao.getTransactionCount(
      wardId: wardId,
      startDate: monthStart,
    );

    final pendingSync = await _syncQueueDao.getPendingCount();
    final revenueByService = await getRevenueByService(wardId: wardId);
    final revenueByWard = await getRevenueByWard();
    final dailyRevenue = await getRevenueChartData(
      wardId: wardId,
      startDate: now.subtract(const Duration(days: 7)),
      endDate: now,
    );

    return DashboardSummary(
      todayRevenue: todayRevenue,
      weekRevenue: weekRevenue,
      monthRevenue: monthRevenue,
      todayTransactions: todayTxnCount,
      weekTransactions: weekTxnCount,
      monthTransactions: monthTxnCount,
      pendingSyncCount: pendingSync,
      revenueByService: revenueByService,
      revenueByWard: revenueByWard,
      dailyRevenue: dailyRevenue,
    );
  }
}

// Made with Bob
