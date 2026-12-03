import 'package:equatable/equatable.dart';
import '../../../domain/repositories/sync_repository_interface.dart';

abstract class SyncState extends Equatable {
  const SyncState();

  @override
  List<Object?> get props => [];
}

class SyncInitial extends SyncState {
  const SyncInitial();
}

class SyncIdle extends SyncState {
  final SyncQueueStatus queueStatus;

  const SyncIdle(this.queueStatus);

  @override
  List<Object?> get props => [queueStatus];
}

class SyncInProgress extends SyncState {
  final int currentItem;
  final int totalItems;
  final double progress;

  const SyncInProgress({
    required this.currentItem,
    required this.totalItems,
    required this.progress,
  });

  @override
  List<Object?> get props => [currentItem, totalItems, progress];
}

class SyncSuccess extends SyncState {
  final SyncResult result;
  final DateTime syncedAt;

  const SyncSuccess({required this.result, required this.syncedAt});

  @override
  List<Object?> get props => [result, syncedAt];
}

class SyncPartialSuccess extends SyncState {
  final SyncResult result;
  final DateTime syncedAt;

  const SyncPartialSuccess({required this.result, required this.syncedAt});

  @override
  List<Object?> get props => [result, syncedAt];
}

class SyncError extends SyncState {
  final String message;
  final SyncQueueStatus? queueStatus;

  const SyncError({required this.message, this.queueStatus});

  @override
  List<Object?> get props => [message, queueStatus];
}

class SyncCancelled extends SyncState {
  final SyncQueueStatus queueStatus;

  const SyncCancelled(this.queueStatus);

  @override
  List<Object?> get props => [queueStatus];
}

class SyncQueueLoaded extends SyncState {
  final List<SyncQueueItem> items;
  final SyncQueueStatus status;

  const SyncQueueLoaded({required this.items, required this.status});

  @override
  List<Object?> get props => [items, status];
}

// Made with Bob
