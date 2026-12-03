# Offline Sync Design

## Table of Contents
1. [Overview](#overview)
2. [Offline-First Architecture](#offline-first-architecture)
3. [Local Storage Strategy](#local-storage-strategy)
4. [Sync Queue Management](#sync-queue-management)
5. [Conflict Resolution](#conflict-resolution)
6. [Retry Strategy](#retry-strategy)
7. [Data Consistency](#data-consistency)
8. [Edge Cases](#edge-cases)
9. [Implementation Details](#implementation-details)

---

## Overview

The County Revenue Collection System is designed with an **offline-first** approach, ensuring revenue officers can continue working even without internet connectivity. This document describes the offline sync architecture, conflict resolution strategies, and queue management.

### Key Principles

1. **Local-First**: All operations work on local data first
2. **Automatic Sync**: Background synchronization when online
3. **Conflict Resolution**: Server timestamp wins strategy
4. **Queue Management**: FIFO processing with retry logic
5. **Data Integrity**: Ensure no data loss during sync
6. **User Transparency**: Clear sync status indicators

---

## Offline-First Architecture

### Architecture Layers

```
┌─────────────────────────────────────────────────────────────┐
│                    PRESENTATION LAYER                        │
│  ┌──────────────────────────────────────────────────────┐  │
│  │              Flutter UI Components                   │  │
│  │  - Always reads from local database                  │  │
│  │  - Writes to local database immediately              │  │
│  │  - Shows sync status indicators                      │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                            ↕
┌─────────────────────────────────────────────────────────────┐
│                    STATE MANAGEMENT                          │
│  ┌──────────────────────────────────────────────────────┐  │
│  │                  BLoC Layer                          │  │
│  │  - Manages local and remote state                    │  │
│  │  - Triggers sync operations                          │  │
│  │  - Handles connectivity changes                      │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                            ↕
┌─────────────────────────────────────────────────────────────┐
│                    REPOSITORY LAYER                          │
│  ┌──────────────────────────────────────────────────────┐  │
│  │           Transaction Repository                     │  │
│  │  - Coordinates local and remote data sources         │  │
│  │  - Implements sync logic                             │  │
│  │  - Manages conflict resolution                       │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                            ↕
┌─────────────────────────────────────────────────────────────┐
│                    DATA SOURCES                              │
│  ┌────────────────────┐         ┌────────────────────────┐ │
│  │  Local Database    │         │   Remote API           │ │
│  │  (Drift/SQLite)    │         │   (REST + WebSocket)   │ │
│  │  - Primary source  │         │   - Sync destination   │ │
│  │  - Always available│         │   - When online        │ │
│  └────────────────────┘         └────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### Data Flow Pattern

```
User Action (Create Transaction)
        ↓
1. Save to Local DB (Immediate)
        ↓
2. Update UI (Instant feedback)
        ↓
3. Add to Sync Queue
        ↓
4. Check Connectivity
        ↓
   ┌────┴────┐
   │         │
ONLINE    OFFLINE
   │         │
   ↓         ↓
Sync Now   Queue for later
   │         │
   ↓         └──→ Wait for connectivity
Success           │
   │              ↓
   └──────────→ Sync when online
```

---

## Local Storage Strategy

### Drift Database Schema

```dart
// Local database tables
@DataClassName('LocalTransaction')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get localId => text().unique()(); // UUID for offline tracking
  IntColumn get serverId => integer().nullable()(); // Server ID after sync
  IntColumn get serviceId => integer()();
  IntColumn get amount => integer()();
  TextColumn get paymentMethod => text()();
  TextColumn get payerName => text()();
  TextColumn get payerPhone => text()();
  TextColumn get transactionRef => text().nullable()();
  TextColumn get status => text()(); // pending_sync, synced, failed
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
}

@DataClassName('SyncQueueItem')
class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get localId => text()(); // References transaction.localId
  TextColumn get operation => text()(); // create, update, delete
  TextColumn get payload => text()(); // JSON payload
  TextColumn get status => text()(); // pending, processing, completed, failed
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();
  TextColumn get errorMessage => text().nullable()();
}
```

### Transaction States

```
┌─────────────────────────────────────────────────────────────┐
│                    Transaction States                        │
└─────────────────────────────────────────────────────────────┘

pending_sync ──────┐
                   │
                   ↓
              [Sync Attempt]
                   │
         ┌─────────┴─────────┐
         │                   │
      SUCCESS              FAILURE
         │                   │
         ↓                   ↓
      synced              failed
         │                   │
         │                   ↓
         │              [Retry Logic]
         │                   │
         │         ┌─────────┴─────────┐
         │         │                   │
         │      SUCCESS            MAX RETRIES
         │         │                   │
         └─────────┘                   ↓
                                  manual_review
```

---

## Sync Queue Management

### Queue Processing Strategy

```
┌─────────────────────────────────────────────────────────────┐
│                    Sync Queue Processor                      │
└─────────────────────────────────────────────────────────────┘

1. Connectivity Check
   ├─ OFFLINE → Wait for connectivity
   └─ ONLINE → Proceed to step 2

2. Fetch Pending Items
   ├─ Query: SELECT * FROM sync_queue
   │         WHERE status = 'pending'
   │         ORDER BY created_at ASC
   │         LIMIT 50
   └─ Result: List of pending sync items

3. Group by Operation Type
   ├─ CREATE transactions → Batch sync
   ├─ UPDATE transactions → Individual sync
   └─ DELETE transactions → Individual sync

4. Process Batch (CREATE)
   ├─ Prepare batch payload
   ├─ POST /api/sync/batch
   ├─ Handle response
   └─ Update local database

5. Process Individual (UPDATE/DELETE)
   ├─ For each item
   ├─ Send API request
   ├─ Handle response
   └─ Update sync queue

6. Handle Failures
   ├─ Increment retry_count
   ├─ Calculate backoff delay
   └─ Schedule retry

7. Clean Up
   ├─ Remove completed items (older than 7 days)
   └─ Archive failed items (after max retries)
```

### Batch Sync Implementation

```dart
class SyncService {
  static const int BATCH_SIZE = 50;
  static const int MAX_RETRIES = 5;
  
  Future<SyncResult> syncPendingTransactions() async {
    // 1. Check connectivity
    if (!await _connectivityChecker.isOnline()) {
      return SyncResult.offline();
    }
    
    // 2. Fetch pending items
    final pendingItems = await _syncQueueDao.getPending(limit: BATCH_SIZE);
    
    if (pendingItems.isEmpty) {
      return SyncResult.nothingToSync();
    }
    
    // 3. Group by operation
    final createItems = pendingItems.where((i) => i.operation == 'create');
    final updateItems = pendingItems.where((i) => i.operation == 'update');
    
    // 4. Process creates in batch
    if (createItems.isNotEmpty) {
      await _processBatchCreate(createItems);
    }
    
    // 5. Process updates individually
    for (final item in updateItems) {
      await _processIndividualUpdate(item);
    }
    
    return SyncResult.success(
      synced: pendingItems.length,
      failed: 0,
    );
  }
  
  Future<void> _processBatchCreate(Iterable<SyncQueueItem> items) async {
    try {
      // Mark as processing
      await _syncQueueDao.updateStatus(
        items.map((i) => i.id).toList(),
        'processing',
      );
      
      // Prepare batch payload
      final transactions = await _getTransactionsForSync(items);
      final payload = {
        'transactions': transactions.map((t) => t.toJson()).toList(),
      };
      
      // Send to server
      final response = await _apiClient.post('/sync/batch', data: payload);
      
      // Process response
      final results = response.data['results'] as List;
      
      for (final result in results) {
        final localId = result['local_id'];
        final serverId = result['server_id'];
        final transactionRef = result['transaction_ref'];
        
        // Update local transaction
        await _transactionDao.updateAfterSync(
          localId: localId,
          serverId: serverId,
          transactionRef: transactionRef,
          status: 'synced',
        );
        
        // Mark sync queue item as completed
        await _syncQueueDao.markCompleted(localId);
      }
      
    } catch (e) {
      // Handle batch failure
      await _handleBatchFailure(items, e);
    }
  }
  
  Future<void> _handleBatchFailure(
    Iterable<SyncQueueItem> items,
    dynamic error,
  ) async {
    for (final item in items) {
      final newRetryCount = item.retryCount + 1;
      
      if (newRetryCount >= MAX_RETRIES) {
        // Max retries reached
        await _syncQueueDao.markFailed(
          item.id,
          'Max retries exceeded: ${error.toString()}',
        );
      } else {
        // Schedule retry
        await _syncQueueDao.updateForRetry(
          item.id,
          newRetryCount,
          error.toString(),
        );
      }
    }
  }
}
```

---

## Conflict Resolution

### Conflict Scenarios

```
┌─────────────────────────────────────────────────────────────┐
│                    Conflict Scenarios                        │
└─────────────────────────────────────────────────────────────┘

Scenario 1: Same Transaction Modified Offline and Online
├─ Officer A modifies transaction offline
├─ Officer B modifies same transaction online
├─ Officer A comes online and syncs
└─ CONFLICT: Which version to keep?

Scenario 2: Duplicate Transaction Creation
├─ Officer creates transaction offline
├─ Transaction syncs successfully
├─ Due to network issue, officer doesn't receive confirmation
├─ Officer creates same transaction again
└─ CONFLICT: Duplicate transaction

Scenario 3: Deleted Transaction Modified Offline
├─ Supervisor deletes transaction online
├─ Officer modifies same transaction offline
├─ Officer comes online and syncs
└─ CONFLICT: Transaction doesn't exist on server
```

### Resolution Strategy: Server Timestamp Wins

```
┌─────────────────────────────────────────────────────────────┐
│              Conflict Resolution Algorithm                   │
└─────────────────────────────────────────────────────────────┘

1. Detect Conflict
   ├─ Compare local version with server version
   ├─ Check updated_at timestamps
   └─ Check version numbers

2. Apply Resolution Rule: SERVER WINS
   ├─ Server data is considered authoritative
   ├─ Local changes are overwritten
   └─ User is notified of conflict

3. Preserve Local Changes (Optional)
   ├─ Save conflicted local version to conflict_log table
   ├─ Allow user to review conflicts
   └─ Provide option to reapply changes

4. Update Local Database
   ├─ Replace local data with server data
   ├─ Update version number
   └─ Mark as synced

5. Notify User
   ├─ Show conflict notification
   ├─ Explain what happened
   └─ Provide conflict details
```

### Conflict Resolution Implementation

```dart
class ConflictResolver {
  Future<ConflictResolution> resolveConflict({
    required LocalTransaction localVersion,
    required ServerTransaction serverVersion,
  }) async {
    // 1. Detect conflict
    final hasConflict = _detectConflict(localVersion, serverVersion);
    
    if (!hasConflict) {
      return ConflictResolution.noConflict();
    }
    
    // 2. Log conflict for audit
    await _logConflict(
      localVersion: localVersion,
      serverVersion: serverVersion,
      resolution: 'server_wins',
    );
    
    // 3. Preserve local changes (optional)
    if (_shouldPreserveLocalChanges(localVersion)) {
      await _saveToConflictLog(localVersion);
    }
    
    // 4. Apply server version
    await _transactionDao.update(
      localVersion.id,
      serverVersion.toLocal(),
    );
    
    // 5. Notify user
    _notificationService.showConflictNotification(
      transactionRef: serverVersion.transactionRef,
      message: 'Transaction was updated on server. Local changes overwritten.',
    );
    
    return ConflictResolution.resolved(
      strategy: 'server_wins',
      preservedLocal: true,
    );
  }
  
  bool _detectConflict(
    LocalTransaction local,
    ServerTransaction server,
  ) {
    // Conflict if:
    // 1. Both have been modified
    // 2. Server version is newer
    // 3. Version numbers don't match
    
    return local.updatedAt.isBefore(server.updatedAt) &&
           local.version != server.version;
  }
}
```

### Duplicate Detection

```dart
class DuplicateDetector {
  Future<bool> isDuplicate(LocalTransaction transaction) async {
    // Check for duplicates based on:
    // 1. Same service_id
    // 2. Same amount
    // 3. Same payer_phone
    // 4. Created within 5 minutes
    
    final duplicates = await _transactionDao.findSimilar(
      serviceId: transaction.serviceId,
      amount: transaction.amount,
      payerPhone: transaction.payerPhone,
      timeWindow: Duration(minutes: 5),
    );
    
    return duplicates.isNotEmpty;
  }
  
  Future<void> handleDuplicate(LocalTransaction transaction) async {
    // 1. Mark as duplicate
    await _transactionDao.updateStatus(
      transaction.id,
      'duplicate',
    );
    
    // 2. Remove from sync queue
    await _syncQueueDao.removeByLocalId(transaction.localId);
    
    // 3. Notify user
    _notificationService.showDuplicateWarning(
      transactionRef: transaction.transactionRef,
    );
  }
}
```

---

## Retry Strategy

### Exponential Backoff

```
┌─────────────────────────────────────────────────────────────┐
│                  Retry Schedule                              │
└─────────────────────────────────────────────────────────────┘

Retry 1: Immediate (0 seconds)
Retry 2: 2 seconds
Retry 3: 4 seconds
Retry 4: 8 seconds
Retry 5: 16 seconds
Max Retries: 5

After max retries: Mark as failed, require manual intervention
```

### Retry Implementation

```dart
class RetryStrategy {
  static const int MAX_RETRIES = 5;
  static const Duration BASE_DELAY = Duration(seconds: 2);
  
  Duration calculateDelay(int retryCount) {
    if (retryCount == 0) {
      return Duration.zero; // Immediate first retry
    }
    
    // Exponential backoff: 2^(retryCount-1) * BASE_DELAY
    final multiplier = math.pow(2, retryCount - 1);
    return BASE_DELAY * multiplier.toInt();
  }
  
  Future<void> scheduleRetry(SyncQueueItem item) async {
    final delay = calculateDelay(item.retryCount);
    
    await Future.delayed(delay);
    
    // Attempt sync again
    await _syncService.syncItem(item);
  }
  
  bool shouldRetry(SyncQueueItem item, dynamic error) {
    // Don't retry if:
    // 1. Max retries exceeded
    if (item.retryCount >= MAX_RETRIES) {
      return false;
    }
    
    // 2. Validation error (4xx) - won't succeed on retry
    if (error is DioError && error.response?.statusCode != null) {
      final statusCode = error.response!.statusCode!;
      if (statusCode >= 400 && statusCode < 500) {
        return false; // Client error, don't retry
      }
    }
    
    // 3. Duplicate error
    if (error is DuplicateTransactionError) {
      return false;
    }
    
    // Retry for:
    // - Network errors
    // - Server errors (5xx)
    // - Timeout errors
    return true;
  }
}
```

---

## Data Consistency

### Consistency Guarantees

```
┌─────────────────────────────────────────────────────────────┐
│                  Consistency Model                           │
└─────────────────────────────────────────────────────────────┘

1. Local Consistency (Strong)
   ├─ All local operations are ACID compliant
   ├─ SQLite transactions ensure atomicity
   └─ No partial updates in local database

2. Eventual Consistency (Between Local and Server)
   ├─ Local and server will eventually converge
   ├─ Sync process ensures all changes propagate
   └─ Conflicts resolved with server-wins strategy

3. Read-Your-Writes (Local)
   ├─ User always sees their own changes immediately
   ├─ Changes visible in local database instantly
   └─ No waiting for server confirmation

4. Monotonic Reads (Local)
   ├─ Once synced, data doesn't revert to older version
   ├─ Version numbers prevent rollback
   └─ Timestamps ensure ordering
```

### Transaction Isolation

```dart
class TransactionService {
  Future<void> createTransaction(TransactionData data) async {
    // Use database transaction for atomicity
    await _database.transaction(() async {
      // 1. Insert transaction
      final transaction = await _transactionDao.insert(data);
      
      // 2. Add to sync queue
      await _syncQueueDao.insert(
        SyncQueueItem(
          localId: transaction.localId,
          operation: 'create',
          payload: jsonEncode(transaction.toJson()),
          status: 'pending',
        ),
      );
      
      // Both operations succeed or both fail
    });
  }
}
```

---

## Edge Cases

### Edge Case Handling

```
┌─────────────────────────────────────────────────────────────┐
│                    Edge Cases                                │
└─────────────────────────────────────────────────────────────┘

1. App Killed During Sync
   ├─ Sync queue persists in database
   ├─ Resume sync on next app launch
   └─ Check for "processing" items and reset to "pending"

2. Network Drops Mid-Sync
   ├─ Dio timeout catches network drop
   ├─ Transaction rolled back on server
   ├─ Local item remains in queue
   └─ Retry on next sync attempt

3. Server Returns Partial Success
   ├─ Batch sync may have some successes and some failures
   ├─ Update successful items individually
   ├─ Retry failed items
   └─ Maintain sync queue integrity

4. Clock Skew
   ├─ Use server timestamps for ordering
   ├─ Don't rely on device clock
   └─ Sync server time on app launch

5. Storage Full
   ├─ Monitor available storage
   ├─ Warn user when low
   ├─ Prevent new transactions if critical
   └─ Suggest syncing and clearing old data

6. Multiple Devices Same User
   ├─ Each device has own local database
   ├─ Server is source of truth
   ├─ Conflicts resolved with server-wins
   └─ Real-time updates via WebSocket
```

### Implementation: Resume Sync After App Kill

```dart
class SyncRecoveryService {
  Future<void> recoverFromAppKill() async {
    // 1. Find items stuck in "processing" state
    final stuckItems = await _syncQueueDao.getByStatus('processing');
    
    // 2. Reset to "pending" for retry
    for (final item in stuckItems) {
      await _syncQueueDao.updateStatus(item.id, 'pending');
    }
    
    // 3. Trigger sync
    await _syncService.syncPendingTransactions();
  }
  
  Future<void> initializeApp() async {
    // Called on app startup
    await recoverFromAppKill();
  }
}
```

---

## Implementation Details

### Connectivity Monitoring

```dart
class ConnectivityMonitor {
  final _connectivityController = StreamController<ConnectivityStatus>.broadcast();
  
  Stream<ConnectivityStatus> get connectivityStream => 
    _connectivityController.stream;
  
  void initialize() {
    // Listen to connectivity changes
    Connectivity().onConnectivityChanged.listen((result) {
      final isOnline = result != ConnectivityResult.none;
      
      _connectivityController.add(
        isOnline ? ConnectivityStatus.online : ConnectivityStatus.offline,
      );
      
      // Trigger sync when coming online
      if (isOnline) {
        _syncService.syncPendingTransactions();
      }
    });
  }
}
```

### Sync Status UI

```dart
class SyncStatusWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncCubit, SyncState>(
      builder: (context, state) {
        if (state is SyncInProgress) {
          return LinearProgressIndicator(
            value: state.progress,
          );
        }
        
        if (state is SyncOffline) {
          return Container(
            color: Colors.orange,
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Icon(Icons.cloud_off, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Working offline - ${state.pendingCount} items to sync',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          );
        }
        
        if (state is SyncError) {
          return Container(
            color: Colors.red,
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Sync error: ${state.message}',
                  style: TextStyle(color: Colors.white),
                ),
                Spacer(),
                TextButton(
                  onPressed: () => context.read<SyncCubit>().retry(),
                  child: Text('RETRY', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        }
        
        return SizedBox.shrink(); // Synced, no indicator needed
      },
    );
  }
}
```

---

## Performance Considerations

### Optimization Strategies

1. **Batch Processing**: Sync up to 50 transactions per batch
2. **Incremental Sync**: Only sync changed data
3. **Background Sync**: Use WorkManager for background sync
4. **Compression**: Compress large payloads
5. **Pagination**: Fetch server data in pages
6. **Indexing**: Index sync_queue for fast queries
7. **Cleanup**: Remove old completed sync items

### Monitoring Metrics

- **Sync Queue Size**: Number of pending items
- **Sync Success Rate**: Percentage of successful syncs
- **Average Sync Time**: Time to sync batch
- **Retry Rate**: Percentage of items requiring retry
- **Conflict Rate**: Number of conflicts per sync

---

## Related Documentation

- [System Architecture](./README.md)
- [Data Flow](./data_flow.md)
- [County Isolation Design](./county_isolation_design.md)

---

**Last Updated**: June 2026  
**Version**: 1.0.0