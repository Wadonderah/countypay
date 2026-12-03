import 'package:drift/drift.dart';
import '../database.dart';
import '../drift_tables.dart';
import '../../../domain/entities/revenue_service.dart' as domain;
import '../../../domain/entities/ward.dart' as ward_entity;

part 'revenue_services_dao.g.dart';

/// Data Access Object for Revenue Services
@DriftAccessor(tables: [RevenueServices, Wards])
class RevenueServicesDao extends DatabaseAccessor<AppDatabase>
    with _$RevenueServicesDaoMixin {
  RevenueServicesDao(AppDatabase db) : super(db);

  /// Get all services
  Future<List<RevenueServiceData>> getAllServices({bool activeOnly = true}) {
    final query = select(revenueServices);

    if (activeOnly) {
      query.where((s) => s.isActive.equals(true));
    }

    query.orderBy([(s) => OrderingTerm.asc(s.name)]);
    return query.get();
  }

  /// Get service by ID
  Future<RevenueServiceData?> getServiceById(String id) {
    return (select(
      revenueServices,
    )..where((s) => s.id.equals(id))).getSingleOrNull();
  }

  /// Search services
  Future<List<RevenueServiceData>> searchServices(String query) {
    return (select(revenueServices)
          ..where(
            (s) =>
                s.name.contains(query) |
                s.description.contains(query) |
                s.serviceType.contains(query),
          )
          ..orderBy([(s) => OrderingTerm.asc(s.name)]))
        .get();
  }

  /// Get services by type
  Future<List<RevenueServiceData>> getServicesByType(String serviceType) {
    return (select(revenueServices)
          ..where((s) => s.serviceType.equals(serviceType))
          ..orderBy([(s) => OrderingTerm.asc(s.name)]))
        .get();
  }

  /// Insert or update service
  Future<void> upsertService(RevenueServiceData service) {
    return into(revenueServices).insertOnConflictUpdate(service);
  }

  /// Batch insert services
  Future<void> batchInsertServices(List<RevenueServiceData> services) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(revenueServices, services);
    });
  }

  /// Delete service
  Future<int> deleteService(String id) {
    return (delete(revenueServices)..where((s) => s.id.equals(id))).go();
  }

  /// Watch services
  Stream<List<RevenueServiceData>> watchServices({bool activeOnly = true}) {
    final query = select(revenueServices);

    if (activeOnly) {
      query.where((s) => s.isActive.equals(true));
    }

    query.orderBy([(s) => OrderingTerm.asc(s.name)]);
    return query.watch();
  }

  /// Get all wards
  Future<List<WardData>> getAllWards({bool activeOnly = true}) {
    final query = select(wards);

    if (activeOnly) {
      query.where((w) => w.isActive.equals(true));
    }

    query.orderBy([(w) => OrderingTerm.asc(w.name)]);
    return query.get();
  }

  /// Get ward by ID
  Future<WardData?> getWardById(String id) {
    return (select(wards)..where((w) => w.id.equals(id))).getSingleOrNull();
  }

  /// Search wards
  Future<List<WardData>> searchWards(String query) {
    return (select(wards)
          ..where((w) => w.name.contains(query) | w.code.contains(query))
          ..orderBy([(w) => OrderingTerm.asc(w.name)]))
        .get();
  }

  /// Insert or update ward
  Future<void> upsertWard(WardData ward) {
    return into(wards).insertOnConflictUpdate(ward);
  }

  /// Batch insert wards
  Future<void> batchInsertWards(List<WardData> wardsList) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(wards, wardsList);
    });
  }

  /// Watch wards
  Stream<List<WardData>> watchWards({bool activeOnly = true}) {
    final query = select(wards);

    if (activeOnly) {
      query.where((w) => w.isActive.equals(true));
    }

    query.orderBy([(w) => OrderingTerm.asc(w.name)]);
    return query.watch();
  }

  /// Convert RevenueServiceData to domain RevenueService
  domain.RevenueService serviceToDomain(RevenueServiceData data) {
    return domain.RevenueService(
      id: data.id,
      countyId: data.countyId,
      name: data.name,
      description: data.description,
      amountMinor: (data.amount * 100).round(),
      serviceType: data.serviceType,
      isActive: data.isActive,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
    );
  }

  /// Convert WardData to domain Ward
  ward_entity.Ward wardToDomain(WardData data) {
    return ward_entity.Ward(
      id: data.id,
      countyId: data.countyId,
      name: data.name,
      code: data.code,
      isActive: data.isActive,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
    );
  }
}

// Made with Bob
