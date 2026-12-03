import 'dart:async';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../../core/network/connectivity_checker.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/sync_repository_interface.dart';
import '../local/database.dart';
import '../local/dao/sync_queue_dao.dart';
import '../local/dao/transactions_dao.dart';
import '../remote/api_client.dart';
import '../remote/endpoints.dart';
import 'county_scoped_repository.dart';

/// Concrete implementation of [SyncRepositoryInterface]
class SyncRepositoryImpl extends CountyScopedRepository
    implements SyncRepositoryInterface {
  final SyncQueueDao _syncQueueDao;
  final TransactionsDao _transactionsDao;
  final ApiClient _apiClient;
  final ConnectivityChecker _connectivityChecker;
  final _uuid = const Uuid();

  final _syncStatusController = StreamController<SyncStatus>.broadcast();
  bool _isSyncing = false;
  DateTime? _lastSyncAt;

  SyncRepositoryImpl({
    required SyncQueueDao syncQueueDao,
    required TransactionsDao transactionsDao,
    required ApiClient apiClient,
    required ConnectivityChecker connectivityChecker,
    required String countyId,
  }) : _syncQueueDao = syncQueueDao,
       _transactionsDao = transactionsDao,
       _apiClient = apiClient,
       _connectivityChecker = connectivityChecker,
       super(countyId: countyId);

  @override
  Future<SyncResult> syncPendingTransactions() async {
    if (_isSyncing) {
      return const SyncResult(
        totalItems: 0,
        successCount: 0,
        failureCount: 0,
        successfulIds: [],
        errors: [],
      );
    }

    if (!await _connectivityChecker.checkConnectivity()) {
      _syncStatusController.add(SyncStatus.error);
      return const SyncResult(
        totalItems: 0,
        successCount: 0,
        failureCount: 0,
        successfulIds: [],
        errors: [
          SyncError(
            transactionId: '',
            message: 'No internet connection',
            retryCount: 0,
          ),
        ],
      );
    }

    _isSyncing = true;
    _syncStatusController.add(SyncStatus.syncing);

    final pendingItems = await _syncQueueDao.getPendingItems();
    if (pendingItems.isEmpty) {
      _isSyncing = false;
      _syncStatusController.add(SyncStatus.success);
      return const SyncResult(
        totalItems: 0,
        successCount: 0,
        failureCount: 0,
        successfulIds: [],
        errors: [],
      );
    }

    int successCount = 0;
    int failureCount = 0;
    final successfulIds = <String>[];
    final errors = <SyncError>[];

    final transactionsBatch = pendingItems.map((item) {
      try {
        return jsonDecode(item.payload) as Map<String, dynamic>;
      } catch (_) {
        return <String, dynamic>{'clientTransactionId': item.transactionId};
      }
    }).toList();

    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        Endpoints.syncBatch,
        data: {'transactions': transactionsBatch},
      );

      final envelope = response.data;
      final data = envelope?['data'] is Map<String, dynamic>
          ? envelope!['data'] as Map<String, dynamic>
          : envelope;
      final rawResults = data?['results'];
      if (rawResults is! List) {
        throw const FormatException('Sync response did not include results');
      }

      final resultsByClientId = <String, Map<String, dynamic>>{};
      for (final rawResult in rawResults) {
        if (rawResult is! Map<String, dynamic>) continue;
        final clientId = rawResult['clientTransactionId'];
        if (clientId is String && clientId.isNotEmpty) {
          resultsByClientId[clientId] = rawResult;
        }
      }

      for (final item in pendingItems) {
        final result = resultsByClientId[item.transactionId];
        if (result == null) {
          await _recordFailure(
            item,
            'The server did not confirm this transaction. It remains queued.',
            errors,
          );
          failureCount++;
          continue;
        }

        if (result['syncStatus'] == 'synced') {
          // The local row key is the clientTransactionId. The server's numeric
          // transactionId is a different identifier and must never be used here.
          await _transactionsDao.markAsSynced(item.transactionId);
          await _syncQueueDao.removeByTransactionId(item.transactionId);
          successfulIds.add(item.transactionId);
          successCount++;
        } else {
          final message = result['message'];
          final errorMessage = message is String && message.isNotEmpty
              ? message
              : 'The server rejected this transaction. It remains queued.';
          await _recordFailure(item, errorMessage, errors);
          failureCount++;
        }
      }
    } catch (e) {
      for (final item in pendingItems) {
        await _syncQueueDao.updateStatus(
          id: item.id,
          status: 'failed',
          errorMessage: e.toString(),
        );
        await _syncQueueDao.incrementRetryCount(item.id);
        errors.add(
          SyncError(
            transactionId: item.transactionId,
            message: e.toString(),
            retryCount: item.retryCount + 1,
          ),
        );
        failureCount++;
      }
    } finally {
      _isSyncing = false;
      _lastSyncAt = DateTime.now();
      if (failureCount == 0) {
        _syncStatusController.add(SyncStatus.success);
      } else {
        _syncStatusController.add(SyncStatus.error);
      }
    }

    return SyncResult(
      totalItems: pendingItems.length,
      successCount: successCount,
      failureCount: failureCount,
      successfulIds: successfulIds,
      errors: errors,
    );
  }

  @override
  Future<bool> syncTransaction(String transactionId) async {
    final txnData = await _transactionsDao.getTransactionById(transactionId);
    if (txnData == null) return false;

    if (!await _connectivityChecker.checkConnectivity()) return false;

    final txn = _transactionsDao.toDomain(txnData);
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        Endpoints.transactions,
        data: txn.toJson(),
      );

      final envelope = response.data;
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          envelope is Map<String, dynamic> &&
          envelope['success'] == true) {
        await _transactionsDao.markAsSynced(transactionId);
        await _syncQueueDao.removeByTransactionId(transactionId);
        return true;
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<SyncQueueStatus> getSyncQueueStatus() async {
    final pendingCount = await _syncQueueDao.getPendingCount();
    final failedCount = await _syncQueueDao.getFailedCount();
    return SyncQueueStatus(
      pendingCount: pendingCount,
      failedCount: failedCount,
      totalCount: pendingCount + failedCount,
      lastSyncAt: _lastSyncAt,
    );
  }

  @override
  Future<void> clearSyncQueue() async {
    await _syncQueueDao.clearSyncedItems();
  }

  @override
  Future<void> addToSyncQueue(Transaction transaction) async {
    await _syncQueueDao.addToQueue(
      id: _uuid.v4(),
      transactionId: transaction.id,
      payload: jsonEncode(transaction.toCreateRequestJson()),
    );
  }

  @override
  Future<void> removeFromSyncQueue(String transactionId) async {
    await _syncQueueDao.removeByTransactionId(transactionId);
  }

  Future<void> _recordFailure(
    SyncQueueData item,
    String message,
    List<SyncError> errors,
  ) async {
    await _syncQueueDao.updateStatus(
      id: item.id,
      status: 'failed',
      errorMessage: message,
    );
    await _syncQueueDao.incrementRetryCount(item.id);
    errors.add(
      SyncError(
        transactionId: item.transactionId,
        message: message,
        retryCount: item.retryCount + 1,
      ),
    );
  }

  @override
  Future<List<SyncQueueItem>> getFailedSyncItems() async {
    final items = await _syncQueueDao.getFailedItems();
    return items.map((item) {
      Map<String, dynamic> payload = {};
      try {
        payload = jsonDecode(item.payload) as Map<String, dynamic>;
      } catch (_) {}
      return SyncQueueItem(
        id: item.id,
        transactionId: item.transactionId,
        payload: payload,
        retryCount: item.retryCount,
        status: item.status,
        errorMessage: item.errorMessage,
        createdAt: item.createdAt,
        lastAttemptAt: item.lastAttemptAt,
      );
    }).toList();
  }

  @override
  Future<SyncResult> retryFailedSyncs() async {
    final failedItems = await _syncQueueDao.getFailedItems();
    for (final item in failedItems) {
      await _syncQueueDao.updateStatus(id: item.id, status: 'pending');
    }
    return syncPendingTransactions();
  }

  @override
  Stream<SyncStatus> watchSyncStatus() {
    return _syncStatusController.stream;
  }

  @override
  Future<bool> isSyncInProgress() async {
    return _isSyncing;
  }

  @override
  Future<void> cancelSync() async {
    _isSyncing = false;
    _syncStatusController.add(SyncStatus.idle);
  }
}

// Made with Bob
