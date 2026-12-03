import 'package:equatable/equatable.dart';
import '../../../domain/entities/dashboard_summary.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardLoaded extends DashboardState {
  final DashboardSummary summary;
  final DateTime lastUpdated;

  const DashboardLoaded({required this.summary, required this.lastUpdated});

  @override
  List<Object?> get props => [summary, lastUpdated];
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError(this.message);

  @override
  List<Object?> get props => [message];
}

class DashboardRefreshing extends DashboardState {
  final DashboardSummary currentSummary;

  const DashboardRefreshing(this.currentSummary);

  @override
  List<Object?> get props => [currentSummary];
}

// Made with Bob
