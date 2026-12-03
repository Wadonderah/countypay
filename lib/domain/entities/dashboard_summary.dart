/// Dashboard summary entity for revenue analytics
class DashboardSummary {
  final double todayRevenue;
  final double weekRevenue;
  final double monthRevenue;
  final int todayTransactions;
  final int weekTransactions;
  final int monthTransactions;
  final int pendingSyncCount;
  final List<RevenueByService> revenueByService;
  final List<RevenueByWard> revenueByWard;
  final List<DailyRevenue> dailyRevenue;

  const DashboardSummary({
    required this.todayRevenue,
    required this.weekRevenue,
    required this.monthRevenue,
    required this.todayTransactions,
    required this.weekTransactions,
    required this.monthTransactions,
    required this.pendingSyncCount,
    required this.revenueByService,
    required this.revenueByWard,
    required this.dailyRevenue,
  });

  /// Create DashboardSummary from JSON
  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      todayRevenue: (json['today_revenue'] as num).toDouble(),
      weekRevenue: (json['week_revenue'] as num).toDouble(),
      monthRevenue: (json['month_revenue'] as num).toDouble(),
      todayTransactions: json['today_transactions'] as int,
      weekTransactions: json['week_transactions'] as int,
      monthTransactions: json['month_transactions'] as int,
      pendingSyncCount: json['pending_sync_count'] as int? ?? 0,
      revenueByService:
          (json['revenue_by_service'] as List<dynamic>?)
              ?.map((e) => RevenueByService.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      revenueByWard:
          (json['revenue_by_ward'] as List<dynamic>?)
              ?.map((e) => RevenueByWard.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      dailyRevenue:
          (json['daily_revenue'] as List<dynamic>?)
              ?.map((e) => DailyRevenue.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  /// Convert DashboardSummary to JSON
  Map<String, dynamic> toJson() {
    return {
      'today_revenue': todayRevenue,
      'week_revenue': weekRevenue,
      'month_revenue': monthRevenue,
      'today_transactions': todayTransactions,
      'week_transactions': weekTransactions,
      'month_transactions': monthTransactions,
      'pending_sync_count': pendingSyncCount,
      'revenue_by_service': revenueByService.map((e) => e.toJson()).toList(),
      'revenue_by_ward': revenueByWard.map((e) => e.toJson()).toList(),
      'daily_revenue': dailyRevenue.map((e) => e.toJson()).toList(),
    };
  }

  @override
  String toString() {
    return 'DashboardSummary(today: $todayRevenue, week: $weekRevenue, month: $monthRevenue)';
  }
}

/// Revenue breakdown by service type
class RevenueByService {
  final String serviceId;
  final String serviceName;
  final double amount;
  final int transactionCount;

  const RevenueByService({
    required this.serviceId,
    required this.serviceName,
    required this.amount,
    required this.transactionCount,
  });

  factory RevenueByService.fromJson(Map<String, dynamic> json) {
    return RevenueByService(
      serviceId: json['service_id'] as String,
      serviceName: json['service_name'] as String,
      amount: (json['amount'] as num).toDouble(),
      transactionCount: json['transaction_count'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'service_id': serviceId,
      'service_name': serviceName,
      'amount': amount,
      'transaction_count': transactionCount,
    };
  }

  @override
  String toString() {
    return 'RevenueByService(name: $serviceName, amount: $amount, count: $transactionCount)';
  }
}

/// Revenue breakdown by ward
class RevenueByWard {
  final String wardId;
  final String wardName;
  final double amount;
  final int transactionCount;

  const RevenueByWard({
    required this.wardId,
    required this.wardName,
    required this.amount,
    required this.transactionCount,
  });

  factory RevenueByWard.fromJson(Map<String, dynamic> json) {
    return RevenueByWard(
      wardId: json['ward_id'] as String,
      wardName: json['ward_name'] as String,
      amount: (json['amount'] as num).toDouble(),
      transactionCount: json['transaction_count'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ward_id': wardId,
      'ward_name': wardName,
      'amount': amount,
      'transaction_count': transactionCount,
    };
  }

  @override
  String toString() {
    return 'RevenueByWard(name: $wardName, amount: $amount, count: $transactionCount)';
  }
}

/// Daily revenue for charts
class DailyRevenue {
  final DateTime date;
  final double amount;
  final int transactionCount;

  const DailyRevenue({
    required this.date,
    required this.amount,
    required this.transactionCount,
  });

  factory DailyRevenue.fromJson(Map<String, dynamic> json) {
    return DailyRevenue(
      date: DateTime.parse(json['date'] as String),
      amount: (json['amount'] as num).toDouble(),
      transactionCount: json['transaction_count'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'amount': amount,
      'transaction_count': transactionCount,
    };
  }

  @override
  String toString() {
    return 'DailyRevenue(date: $date, amount: $amount, count: $transactionCount)';
  }
}

// Made with Bob
