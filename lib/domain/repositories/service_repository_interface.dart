import '../entities/revenue_service.dart';
import '../entities/ward.dart';

/// Service repository interface
/// Defines contract for revenue service and ward operations
abstract class ServiceRepositoryInterface {
  /// Get all revenue services for the county
  Future<List<RevenueService>> getServices({bool activeOnly = true});

  /// Get service by ID
  Future<RevenueService?> getServiceById(String id);

  /// Search services by name or type
  Future<List<RevenueService>> searchServices(String query);

  /// Get services by type
  Future<List<RevenueService>> getServicesByType(String serviceType);

  /// Create a new service (CFO only)
  Future<RevenueService> createService({
    required String name,
    String? description,
    required double amount,
    required String serviceType,
  });

  /// Update service (CFO only)
  Future<RevenueService> updateService({
    required String id,
    String? name,
    String? description,
    double? amount,
    String? serviceType,
    bool? isActive,
  });

  /// Delete service (CFO only)
  Future<void> deleteService(String id);

  /// Get all wards for the county
  Future<List<Ward>> getWards({bool activeOnly = true});

  /// Get ward by ID
  Future<Ward?> getWardById(String id);

  /// Search wards by name
  Future<List<Ward>> searchWards(String query);

  /// Stream of services (for real-time updates)
  Stream<List<RevenueService>> watchServices();

  /// Stream of wards (for real-time updates)
  Stream<List<Ward>> watchWards();

  /// Sync services from server
  Future<void> syncServices();

  /// Sync wards from server
  Future<void> syncWards();

  /// Get service types
  Future<List<String>> getServiceTypes();
}

// Made with Bob
