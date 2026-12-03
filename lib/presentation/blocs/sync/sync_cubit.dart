import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/sync_repository_interface.dart' as repo;
import '../../../domain/entities/transaction.dart';
import 'sync_state.dart';

class SyncCubit extends Cubit<SyncState> {
  final repo.SyncRepositoryInterface _syncRepository;
  StreamSubscription<repo.SyncStatus>? _syncStatusSubscription;
  bool _isSyncing = false;

  SyncCubit({required repo.SyncRepositoryInterface syncRepository})
    : _syncRepository = syncRepository,
      super(const SyncInitial());

  @override
  Future<void> close() {
    _syncStatusSubscription?.cancel();
    return super.close();
  }

  /// Initialize sync cubit and load queue status
  Future<void> initialize() async {
    try {
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncIdle(status));
      _watchSyncStatus();
    } catch (e) {
      emit(SyncError(message: e.toString()));
    }
  }

  /// Sync all pending transactions
  Future<void> syncPendingTransactions() async {
    if (_isSyncing) return;

    try {
      _isSyncing = true;

      final status = await _syncRepository.getSyncQueueStatus();
      if (status.pendingCount == 0) {
        emit(SyncIdle(status));
        _isSyncing = false;
        return;
      }

      emit(
        SyncInProgress(
          currentItem: 0,
          totalItems: status.pendingCount,
          progress: 0.0,
        ),
      );

      final result = await _syncRepository.syncPendingTransactions();

      if (result.isSuccess) {
        emit(SyncSuccess(result: result, syncedAt: DateTime.now()));
      } else if (result.successCount > 0) {
        emit(SyncPartialSuccess(result: result, syncedAt: DateTime.now()));
      } else {
        final newStatus = await _syncRepository.getSyncQueueStatus();
        emit(
          SyncError(
            message: 'Sync failed: ${result.errors.length} errors',
            queueStatus: newStatus,
          ),
        );
      }

      // Return to idle state after a delay
      await Future.delayed(const Duration(seconds: 2));
      final finalStatus = await _syncRepository.getSyncQueueStatus();
      emit(SyncIdle(finalStatus));
    } catch (e) {
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncError(message: e.toString(), queueStatus: status));
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync a single transaction
  Future<void> syncSingleTransaction(String transactionId) async {
    try {
      emit(SyncInProgress(currentItem: 1, totalItems: 1, progress: 0.5));

      final success = await _syncRepository.syncTransaction(transactionId);

      if (success) {
        final status = await _syncRepository.getSyncQueueStatus();
        emit(
          SyncSuccess(
            result: repo.SyncResult(
              totalItems: 1,
              successCount: 1,
              failureCount: 0,
              successfulIds: [transactionId],
              errors: const [],
            ),
            syncedAt: DateTime.now(),
          ),
        );

        await Future.delayed(const Duration(seconds: 1));
        emit(SyncIdle(status));
      } else {
        final status = await _syncRepository.getSyncQueueStatus();
        emit(
          SyncError(message: 'Failed to sync transaction', queueStatus: status),
        );
      }
    } catch (e) {
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncError(message: e.toString(), queueStatus: status));
    }
  }

  /// Retry failed sync items
  Future<void> retryFailedSyncs() async {
    if (_isSyncing) return;

    try {
      _isSyncing = true;

      final failedItems = await _syncRepository.getFailedSyncItems();
      if (failedItems.isEmpty) {
        final status = await _syncRepository.getSyncQueueStatus();
        emit(SyncIdle(status));
        _isSyncing = false;
        return;
      }

      emit(
        SyncInProgress(
          currentItem: 0,
          totalItems: failedItems.length,
          progress: 0.0,
        ),
      );

      final result = await _syncRepository.retryFailedSyncs();

      if (result.isSuccess) {
        emit(SyncSuccess(result: result, syncedAt: DateTime.now()));
      } else if (result.successCount > 0) {
        emit(SyncPartialSuccess(result: result, syncedAt: DateTime.now()));
      } else {
        final status = await _syncRepository.getSyncQueueStatus();
        emit(
          SyncError(
            message: 'Retry failed: ${result.errors.length} errors',
            queueStatus: status,
          ),
        );
      }

      await Future.delayed(const Duration(seconds: 2));
      final finalStatus = await _syncRepository.getSyncQueueStatus();
      emit(SyncIdle(finalStatus));
    } catch (e) {
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncError(message: e.toString(), queueStatus: status));
    } finally {
      _isSyncing = false;
    }
  }

  /// Get sync queue status
  Future<void> loadSyncQueueStatus() async {
    try {
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncIdle(status));
    } catch (e) {
      emit(SyncError(message: e.toString()));
    }
  }

  /// Get failed sync items
  Future<void> loadFailedSyncItems() async {
    try {
      final items = await _syncRepository.getFailedSyncItems();
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncQueueLoaded(items: items, status: status));
    } catch (e) {
      emit(SyncError(message: e.toString()));
    }
  }

  /// Add transaction to sync queue
  Future<void> addToSyncQueue(Transaction transaction) async {
    try {
      await _syncRepository.addToSyncQueue(transaction);
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncIdle(status));
    } catch (e) {
      emit(SyncError(message: e.toString()));
    }
  }

  /// Remove transaction from sync queue
  Future<void> removeFromSyncQueue(String transactionId) async {
    try {
      await _syncRepository.removeFromSyncQueue(transactionId);
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncIdle(status));
    } catch (e) {
      emit(SyncError(message: e.toString()));
    }
  }

  /// Clear sync queue
  Future<void> clearSyncQueue() async {
    try {
      await _syncRepository.clearSyncQueue();
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncIdle(status));
    } catch (e) {
      emit(SyncError(message: e.toString()));
    }
  }

  /// Cancel ongoing sync
  Future<void> cancelSync() async {
    try {
      await _syncRepository.cancelSync();
      final status = await _syncRepository.getSyncQueueStatus();
      emit(SyncCancelled(status));
      _isSyncing = false;
    } catch (e) {
      emit(SyncError(message: e.toString()));
    }
  }

  /// Watch sync status changes
  void _watchSyncStatus() {
    _syncStatusSubscription?.cancel();
    _syncStatusSubscription = _syncRepository.watchSyncStatus().listen(
      (status) async {
        switch (status) {
          case repo.SyncStatus.idle:
            final queueStatus = await _syncRepository.getSyncQueueStatus();
            emit(SyncIdle(queueStatus));
            break;
          case repo.SyncStatus.syncing:
            // Status is already being managed by syncPendingTransactions
            break;
          case repo.SyncStatus.success:
            // Status is already being managed by syncPendingTransactions
            break;
          case repo.SyncStatus.error:
            final queueStatus = await _syncRepository.getSyncQueueStatus();
            emit(
              SyncError(
                message: 'Sync error occurred',
                queueStatus: queueStatus,
              ),
            );
            break;
        }
      },
      onError: (error) {
        emit(SyncError(message: error.toString()));
      },
    );
  }

  /// Check if sync is currently in progress
  bool get isSyncing => _isSyncing;

  /// Auto-sync when online (can be called periodically)
  Future<void> autoSync() async {
    if (_isSyncing) return;

    final status = await _syncRepository.getSyncQueueStatus();
    if (status.hasPending) {
      await syncPendingTransactions();
    }
  }
}

// Made with Bob
