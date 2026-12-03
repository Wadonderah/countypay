import '../entities/transaction.dart';

/// Sync repository interface
/// Defines contract for offline sync operations
abstract class SyncRepositoryInterface {
  /// Sync all pending transactions to server
  /// Returns list of successfully synced transaction IDs
  Future<SyncResult> syncPendingTransactions();

  /// Sync a single transaction
  Future<bool> syncTransaction(String transactionId);

  /// Get sync queue status
  Future<SyncQueueStatus> getSyncQueueStatus();

  /// Clear sync queue (after successful sync)
  Future<void> clearSyncQueue();

  /// Add transaction to sync queue
  Future<void> addToSyncQueue(Transaction transaction);

  /// Remove transaction from sync queue
  Future<void> removeFromSyncQueue(String transactionId);

  /// Get failed sync items
  Future<List<SyncQueueItem>> getFailedSyncItems();

  /// Retry failed sync items
  Future<SyncResult> retryFailedSyncs();

  /// Stream of sync status changes
  Stream<SyncStatus> watchSyncStatus();

  /// Check if sync is in progress
  Future<bool> isSyncInProgress();

  /// Cancel ongoing sync
  Future<void> cancelSync();
}

/// Result of a sync operation
class SyncResult {
  final int totalItems;
  final int successCount;
  final int failureCount;
  final List<String> successfulIds;
  final List<SyncError> errors;

  const SyncResult({
    required this.totalItems,
    required this.successCount,
    required this.failureCount,
    required this.successfulIds,
    required this.errors,
  });

  bool get isSuccess => failureCount == 0;
  bool get hasErrors => errors.isNotEmpty;

  @override
  String toString() {
    return 'SyncResult(total: $totalItems, success: $successCount, failed: $failureCount)';
  }
}

/// Sync queue status
class SyncQueueStatus {
  final int pendingCount;
  final int failedCount;
  final int totalCount;
  final DateTime? lastSyncAt;

  const SyncQueueStatus({
    required this.pendingCount,
    required this.failedCount,
    required this.totalCount,
    this.lastSyncAt,
  });

  bool get hasPending => pendingCount > 0;
  bool get hasFailed => failedCount > 0;

  @override
  String toString() {
    return 'SyncQueueStatus(pending: $pendingCount, failed: $failedCount, total: $totalCount)';
  }
}

/// Sync queue item
class SyncQueueItem {
  final String id;
  final String transactionId;
  final Map<String, dynamic> payload;
  final int retryCount;
  final String status; // 'pending', 'syncing', 'failed', 'synced'
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? lastAttemptAt;

  const SyncQueueItem({
    required this.id,
    required this.transactionId,
    required this.payload,
    required this.retryCount,
    required this.status,
    this.errorMessage,
    required this.createdAt,
    this.lastAttemptAt,
  });

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    return SyncQueueItem(
      id: json['id'] as String,
      transactionId: json['transaction_id'] as String,
      payload: json['payload'] as Map<String, dynamic>,
      retryCount: json['retry_count'] as int,
      status: json['status'] as String,
      errorMessage: json['error_message'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      lastAttemptAt: json['last_attempt_at'] != null
          ? DateTime.parse(json['last_attempt_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'payload': payload,
      'retry_count': retryCount,
      'status': status,
      'error_message': errorMessage,
      'created_at': createdAt.toIso8601String(),
      'last_attempt_at': lastAttemptAt?.toIso8601String(),
    };
  }
}

/// Sync error
class SyncError {
  final String transactionId;
  final String message;
  final int retryCount;

  const SyncError({
    required this.transactionId,
    required this.message,
    required this.retryCount,
  });

  @override
  String toString() {
    return 'SyncError(txId: $transactionId, message: $message, retries: $retryCount)';
  }
}

/// Sync status for streaming
enum SyncStatus { idle, syncing, success, error }

// Made with Bob
