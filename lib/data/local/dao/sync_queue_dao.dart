import 'package:drift/drift.dart';
import '../database.dart';
import '../drift_tables.dart';

part 'sync_queue_dao.g.dart';

/// Data Access Object for Sync Queue
@DriftAccessor(tables: [SyncQueue])
class SyncQueueDao extends DatabaseAccessor<AppDatabase>
    with _$SyncQueueDaoMixin {
  SyncQueueDao(AppDatabase db) : super(db);

  /// Add item to sync queue
  Future<SyncQueueData> addToQueue({
    required String id,
    required String transactionId,
    required String payload,
  }) async {
    final item = SyncQueueCompanion.insert(
      id: id,
      transactionId: transactionId,
      payload: payload,
      status: 'pending',
      createdAt: DateTime.now(),
    );

    await into(syncQueue).insert(item);
    return (select(syncQueue)..where((s) => s.id.equals(id))).getSingle();
  }

  /// Get pending sync items
  Future<List<SyncQueueData>> getPendingItems() {
    return (select(syncQueue)
          ..where((s) => s.status.equals('pending'))
          ..orderBy([(s) => OrderingTerm.asc(s.createdAt)]))
        .get();
  }

  /// Get failed sync items
  Future<List<SyncQueueData>> getFailedItems() {
    return (select(syncQueue)
          ..where((s) => s.status.equals('failed'))
          ..orderBy([(s) => OrderingTerm.desc(s.lastAttemptAt)]))
        .get();
  }

  /// Update sync status
  Future<bool> updateStatus({
    required String id,
    required String status,
    String? errorMessage,
  }) async {
    final rowsAffected = await (update(syncQueue)
          ..where((s) => s.id.equals(id)))
        .write(
      SyncQueueCompanion(
        status: Value(status),
        errorMessage: Value(errorMessage),
        lastAttemptAt: Value(DateTime.now()),
      ),
    );
    return rowsAffected > 0;
  }

  /// Increment retry count
  Future<bool> incrementRetryCount(String id) async {
    final item = await (select(
      syncQueue,
    )..where((s) => s.id.equals(id))).getSingleOrNull();

    if (item == null) return false;

    final rowsAffected = await (update(syncQueue)
          ..where((s) => s.id.equals(id)))
        .write(
      SyncQueueCompanion(
        retryCount: Value(item.retryCount + 1),
        lastAttemptAt: Value(DateTime.now()),
      ),
    );
    return rowsAffected > 0;
  }

  /// Remove from queue
  Future<int> removeFromQueue(String id) {
    return (delete(syncQueue)..where((s) => s.id.equals(id))).go();
  }

  /// Remove by transaction ID
  Future<int> removeByTransactionId(String transactionId) {
    return (delete(
      syncQueue,
    )..where((s) => s.transactionId.equals(transactionId))).go();
  }

  /// Clear synced items
  Future<int> clearSyncedItems() {
    return (delete(syncQueue)..where((s) => s.status.equals('synced'))).go();
  }

  /// Get pending count
  Future<int> getPendingCount() async {
    final query = selectOnly(syncQueue);
    query.addColumns([syncQueue.id.count()]);
    query.where(syncQueue.status.equals('pending'));

    final result = await query.getSingle();
    return result.read(syncQueue.id.count()) ?? 0;
  }

  /// Get failed count
  Future<int> getFailedCount() async {
    final query = selectOnly(syncQueue);
    query.addColumns([syncQueue.id.count()]);
    query.where(syncQueue.status.equals('failed'));

    final result = await query.getSingle();
    return result.read(syncQueue.id.count()) ?? 0;
  }

  /// Watch pending count
  Stream<int> watchPendingCount() {
    final query = selectOnly(syncQueue);
    query.addColumns([syncQueue.id.count()]);
    query.where(syncQueue.status.equals('pending'));

    return query.watchSingle().map((row) {
      return row.read(syncQueue.id.count()) ?? 0;
    });
  }

  /// Watch failed count
  Stream<int> watchFailedCount() {
    final query = selectOnly(syncQueue);
    query.addColumns([syncQueue.id.count()]);
    query.where(syncQueue.status.equals('failed'));

    return query.watchSingle().map((row) {
      return row.read(syncQueue.id.count()) ?? 0;
    });
  }

  /// Watch all sync queue items
  Stream<List<SyncQueueData>> watchAllItems() {
    return (select(
      syncQueue,
    )..orderBy([(s) => OrderingTerm.desc(s.createdAt)])).watch();
  }
}

// Made with Bob
