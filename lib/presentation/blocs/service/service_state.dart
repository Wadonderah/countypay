import 'package:equatable/equatable.dart';
import '../../../domain/entities/revenue_service.dart';
import '../../../domain/entities/ward.dart';

abstract class ServiceState extends Equatable {
  const ServiceState();

  @override
  List<Object?> get props => [];
}

class ServiceInitial extends ServiceState {
  const ServiceInitial();
}

class ServiceLoading extends ServiceState {
  const ServiceLoading();
}

class ServicesLoaded extends ServiceState {
  final List<RevenueService> services;
  final List<String> serviceTypes;

  const ServicesLoaded({required this.services, required this.serviceTypes});

  @override
  List<Object?> get props => [services, serviceTypes];
}

class ServiceDetailLoaded extends ServiceState {
  final RevenueService service;

  const ServiceDetailLoaded(this.service);

  @override
  List<Object?> get props => [service];
}

class ServiceCreated extends ServiceState {
  final RevenueService service;

  const ServiceCreated(this.service);

  @override
  List<Object?> get props => [service];
}

class ServiceUpdated extends ServiceState {
  final RevenueService service;

  const ServiceUpdated(this.service);

  @override
  List<Object?> get props => [service];
}

class ServiceDeleted extends ServiceState {
  final String serviceId;

  const ServiceDeleted(this.serviceId);

  @override
  List<Object?> get props => [serviceId];
}

class WardsLoaded extends ServiceState {
  final List<Ward> wards;

  const WardsLoaded(this.wards);

  @override
  List<Object?> get props => [wards];
}

class WardDetailLoaded extends ServiceState {
  final Ward ward;

  const WardDetailLoaded(this.ward);

  @override
  List<Object?> get props => [ward];
}

class ServiceSearchResults extends ServiceState {
  final List<RevenueService> results;
  final String query;

  const ServiceSearchResults({required this.results, required this.query});

  @override
  List<Object?> get props => [results, query];
}

class WardSearchResults extends ServiceState {
  final List<Ward> results;
  final String query;

  const WardSearchResults({required this.results, required this.query});

  @override
  List<Object?> get props => [results, query];
}

class ServiceSyncing extends ServiceState {
  const ServiceSyncing();
}

class ServiceSynced extends ServiceState {
  final DateTime syncedAt;

  const ServiceSynced(this.syncedAt);

  @override
  List<Object?> get props => [syncedAt];
}

class ServiceError extends ServiceState {
  final String message;

  const ServiceError(this.message);

  @override
  List<Object?> get props => [message];
}

// Made with Bob
