import '../../core/network/connectivity_checker.dart';
import '../../domain/entities/revenue_service.dart' as domain;
import '../../domain/entities/ward.dart' as domain_ward;
import '../../domain/repositories/service_repository_interface.dart';
import '../local/dao/revenue_services_dao.dart';
import '../local/database.dart';
import '../remote/api_client.dart';
import '../remote/endpoints.dart';
import 'county_scoped_repository.dart';

/// Concrete implementation of [ServiceRepositoryInterface]
class ServiceRepositoryImpl extends CountyScopedRepository
    implements ServiceRepositoryInterface {
  final RevenueServicesDao _revenueServicesDao;
  final ApiClient _apiClient;
  final ConnectivityChecker _connectivityChecker;

  ServiceRepositoryImpl({
    required RevenueServicesDao revenueServicesDao,
    required ApiClient apiClient,
    required ConnectivityChecker connectivityChecker,
    required String countyId,
  }) : _revenueServicesDao = revenueServicesDao,
       _apiClient = apiClient,
       _connectivityChecker = connectivityChecker,
       super(countyId: countyId);

  @override
  Future<List<domain.RevenueService>> getServices({
    bool activeOnly = true,
  }) async {
    if (await _connectivityChecker.checkConnectivity()) {
      try {
        await syncServices();
      } catch (_) {
        // Fall back to local DB if remote fetch fails
      }
    }
    final localData = await _revenueServicesDao.getAllServices(
      activeOnly: activeOnly,
    );
    return localData.map(_revenueServicesDao.serviceToDomain).toList();
  }

  @override
  Future<domain.RevenueService?> getServiceById(String id) async {
    final localData = await _revenueServicesDao.getServiceById(id);
    if (localData != null) {
      final service = _revenueServicesDao.serviceToDomain(localData);
      assertSameCounty(service.countyId);
      return service;
    }

    if (await _connectivityChecker.checkConnectivity()) {
      try {
        final response = await _apiClient.get<Map<String, dynamic>>(
          Endpoints.serviceById(id),
        );
        if (response.data != null) {
          final service = domain.RevenueService.fromJson(response.data!);
          assertSameCounty(service.countyId);
          await _revenueServicesDao.upsertService(
            _domainToServiceData(service),
          );
          return service;
        }
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<List<domain.RevenueService>> searchServices(String query) async {
    final localData = await _revenueServicesDao.searchServices(query);
    return localData.map(_revenueServicesDao.serviceToDomain).toList();
  }

  @override
  Future<List<domain.RevenueService>> getServicesByType(
    String serviceType,
  ) async {
    final localData = await _revenueServicesDao.getServicesByType(serviceType);
    return localData.map(_revenueServicesDao.serviceToDomain).toList();
  }

  @override
  Future<domain.RevenueService> createService({
    required String name,
    String? description,
    required double amount,
    required String serviceType,
  }) async {
    final amountMinor = (amount * 100).round();
    final response = await _apiClient.post<Map<String, dynamic>>(
      Endpoints.services,
      data: {
        'name': name,
        'description': ?description,
        'amountMinor': amountMinor,
        'serviceType': serviceType,
      },
    );

    final data = response.data;
    if (data == null) {
      throw Exception('Failed to create service: Empty response');
    }

    final service = domain.RevenueService.fromJson(data);
    assertSameCounty(service.countyId);
    await _revenueServicesDao.upsertService(_domainToServiceData(service));
    return service;
  }

  @override
  Future<domain.RevenueService> updateService({
    required String id,
    String? name,
    String? description,
    double? amount,
    String? serviceType,
    bool? isActive,
  }) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      Endpoints.serviceById(id),
      data: {
        'name': ?name,
        'description': ?description,
        if (amount != null) 'amountMinor': (amount * 100).round(),
        'serviceType': ?serviceType,
        'isActive': ?isActive,
      },
    );

    final data = response.data;
    if (data == null) {
      throw Exception('Failed to update service: Empty response');
    }

    final service = domain.RevenueService.fromJson(data);
    assertSameCounty(service.countyId);
    await _revenueServicesDao.upsertService(_domainToServiceData(service));
    return service;
  }

  @override
  Future<void> deleteService(String id) async {
    await _apiClient.delete(Endpoints.serviceById(id));
    await _revenueServicesDao.deleteService(id);
  }

  @override
  Future<List<domain_ward.Ward>> getWards({bool activeOnly = true}) async {
    if (await _connectivityChecker.checkConnectivity()) {
      try {
        await syncWards();
      } catch (_) {}
    }
    final localWards = await _revenueServicesDao.getAllWards(
      activeOnly: activeOnly,
    );
    return localWards.map(_revenueServicesDao.wardToDomain).toList();
  }

  @override
  Future<domain_ward.Ward?> getWardById(String id) async {
    final localWard = await _revenueServicesDao.getWardById(id);
    if (localWard != null) {
      return _revenueServicesDao.wardToDomain(localWard);
    }
    if (await _connectivityChecker.checkConnectivity()) {
      try {
        final response = await _apiClient.get<Map<String, dynamic>>(
          Endpoints.wardById(id),
        );
        if (response.data != null) {
          final ward = domain_ward.Ward.fromJson(response.data!);
          await _revenueServicesDao.upsertWard(_domainToWardData(ward));
          return ward;
        }
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<List<domain_ward.Ward>> searchWards(String query) async {
    final localData = await _revenueServicesDao.searchWards(query);
    return localData.map(_revenueServicesDao.wardToDomain).toList();
  }

  @override
  Future<void> syncServices() async {
    final response = await _apiClient.get<List<dynamic>>(Endpoints.services);
    final data = response.data;
    if (data != null) {
      final servicesList = data
          .map(
            (json) =>
                domain.RevenueService.fromJson(json as Map<String, dynamic>),
          )
          .map(_domainToServiceData)
          .toList();
      await _revenueServicesDao.batchInsertServices(servicesList);
    }
  }

  @override
  Future<void> syncWards() async {
    final response = await _apiClient.get<List<dynamic>>(Endpoints.wards);
    final data = response.data;
    if (data != null) {
      final wardsList = data
          .map(
            (json) => domain_ward.Ward.fromJson(json as Map<String, dynamic>),
          )
          .map(_domainToWardData)
          .toList();
      await _revenueServicesDao.batchInsertWards(wardsList);
    }
  }

  @override
  Stream<List<domain.RevenueService>> watchServices() {
    return _revenueServicesDao.watchServices().map(
      (list) => list.map(_revenueServicesDao.serviceToDomain).toList(),
    );
  }

  @override
  Stream<List<domain_ward.Ward>> watchWards() {
    return _revenueServicesDao.watchWards().map(
      (list) => list.map(_revenueServicesDao.wardToDomain).toList(),
    );
  }

  @override
  Future<List<String>> getServiceTypes() async {
    final services = await getServices();
    return services.map((s) => s.serviceType).toSet().toList();
  }

  RevenueServiceData _domainToServiceData(domain.RevenueService service) {
    return RevenueServiceData(
      id: service.id,
      countyId: service.countyId,
      name: service.name,
      description: service.description,
      amount: service.amount,
      serviceType: service.serviceType,
      isActive: service.isActive,
      createdAt: service.createdAt ?? DateTime.now(),
      updatedAt: service.updatedAt,
    );
  }

  WardData _domainToWardData(domain_ward.Ward ward) {
    return WardData(
      id: ward.id,
      countyId: ward.countyId,
      name: ward.name,
      code: ward.code,
      isActive: ward.isActive,
      createdAt: ward.createdAt,
      updatedAt: ward.updatedAt,
    );
  }
}

// Made with Bob
