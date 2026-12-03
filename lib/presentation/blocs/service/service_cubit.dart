import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/service_repository_interface.dart';
import '../../../domain/entities/revenue_service.dart';
import '../../../domain/entities/ward.dart';
import 'service_state.dart';

class ServiceCubit extends Cubit<ServiceState> {
  final ServiceRepositoryInterface _serviceRepository;
  StreamSubscription<List<RevenueService>>? _servicesSubscription;
  StreamSubscription<List<Ward>>? _wardsSubscription;

  ServiceCubit({required ServiceRepositoryInterface serviceRepository})
    : _serviceRepository = serviceRepository,
      super(const ServiceInitial());

  @override
  Future<void> close() {
    _servicesSubscription?.cancel();
    _wardsSubscription?.cancel();
    return super.close();
  }

  /// Load all services
  Future<void> loadServices({bool activeOnly = true}) async {
    try {
      emit(const ServiceLoading());

      final services = await _serviceRepository.getServices(
        activeOnly: activeOnly,
      );
      final serviceTypes = await _serviceRepository.getServiceTypes();

      emit(ServicesLoaded(services: services, serviceTypes: serviceTypes));
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Load service by ID
  Future<void> loadServiceById(String id) async {
    try {
      emit(const ServiceLoading());

      final service = await _serviceRepository.getServiceById(id);

      if (service != null) {
        emit(ServiceDetailLoaded(service));
      } else {
        emit(const ServiceError('Service not found'));
      }
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Search services
  Future<void> searchServices(String query) async {
    try {
      emit(const ServiceLoading());

      final results = await _serviceRepository.searchServices(query);

      emit(ServiceSearchResults(results: results, query: query));
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Get services by type
  Future<void> loadServicesByType(String serviceType) async {
    try {
      emit(const ServiceLoading());

      final services = await _serviceRepository.getServicesByType(serviceType);
      final serviceTypes = await _serviceRepository.getServiceTypes();

      emit(ServicesLoaded(services: services, serviceTypes: serviceTypes));
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Create new service (CFO only)
  Future<void> createService({
    required String name,
    String? description,
    required double amount,
    required String serviceType,
  }) async {
    try {
      emit(const ServiceLoading());

      final service = await _serviceRepository.createService(
        name: name,
        description: description,
        amount: amount,
        serviceType: serviceType,
      );

      emit(ServiceCreated(service));

      // Reload services list
      await loadServices();
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Update service (CFO only)
  Future<void> updateService({
    required String id,
    String? name,
    String? description,
    double? amount,
    String? serviceType,
    bool? isActive,
  }) async {
    try {
      emit(const ServiceLoading());

      final service = await _serviceRepository.updateService(
        id: id,
        name: name,
        description: description,
        amount: amount,
        serviceType: serviceType,
        isActive: isActive,
      );

      emit(ServiceUpdated(service));

      // Reload services list
      await loadServices();
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Delete service (CFO only)
  Future<void> deleteService(String id) async {
    try {
      emit(const ServiceLoading());

      await _serviceRepository.deleteService(id);

      emit(ServiceDeleted(id));

      // Reload services list
      await loadServices();
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Load all wards
  Future<void> loadWards({bool activeOnly = true}) async {
    try {
      emit(const ServiceLoading());

      final wards = await _serviceRepository.getWards(activeOnly: activeOnly);

      emit(WardsLoaded(wards));
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Load ward by ID
  Future<void> loadWardById(String id) async {
    try {
      emit(const ServiceLoading());

      final ward = await _serviceRepository.getWardById(id);

      if (ward != null) {
        emit(WardDetailLoaded(ward));
      } else {
        emit(const ServiceError('Ward not found'));
      }
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Search wards
  Future<void> searchWards(String query) async {
    try {
      emit(const ServiceLoading());

      final results = await _serviceRepository.searchWards(query);

      emit(WardSearchResults(results: results, query: query));
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Sync services from server
  Future<void> syncServices() async {
    try {
      emit(const ServiceSyncing());

      await _serviceRepository.syncServices();

      emit(ServiceSynced(DateTime.now()));

      // Reload services
      await loadServices();
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Sync wards from server
  Future<void> syncWards() async {
    try {
      emit(const ServiceSyncing());

      await _serviceRepository.syncWards();

      emit(ServiceSynced(DateTime.now()));

      // Reload wards
      await loadWards();
    } catch (e) {
      emit(ServiceError(e.toString()));
    }
  }

  /// Watch services in real-time
  void watchServices() {
    _servicesSubscription?.cancel();
    _servicesSubscription = _serviceRepository.watchServices().listen(
      (services) async {
        final serviceTypes = await _serviceRepository.getServiceTypes();
        emit(ServicesLoaded(services: services, serviceTypes: serviceTypes));
      },
      onError: (error) {
        emit(ServiceError(error.toString()));
      },
    );
  }

  /// Watch wards in real-time
  void watchWards() {
    _wardsSubscription?.cancel();
    _wardsSubscription = _serviceRepository.watchWards().listen(
      (wards) {
        emit(WardsLoaded(wards));
      },
      onError: (error) {
        emit(ServiceError(error.toString()));
      },
    );
  }

  /// Stop watching services
  void stopWatchingServices() {
    _servicesSubscription?.cancel();
  }

  /// Stop watching wards
  void stopWatchingWards() {
    _wardsSubscription?.cancel();
  }

  /// Get service types
  Future<List<String>> getServiceTypes() async {
    try {
      return await _serviceRepository.getServiceTypes();
    } catch (e) {
      return [];
    }
  }
}

// Made with Bob
