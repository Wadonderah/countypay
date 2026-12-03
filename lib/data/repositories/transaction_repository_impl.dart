import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../../core/network/connectivity_checker.dart';
import '../../domain/entities/transaction.dart' as domain;
import '../../domain/repositories/auth_repository_interface.dart';
import '../../domain/repositories/transaction_repository_interface.dart';
import '../local/dao/sync_queue_dao.dart';
import '../local/dao/transactions_dao.dart';
import '../remote/api_client.dart';
import '../remote/endpoints.dart';
import 'county_scoped_repository.dart';

/// Concrete implementation of [TransactionRepositoryInterface]
class TransactionRepositoryImpl extends CountyScopedRepository
    implements TransactionRepositoryInterface {
  final TransactionsDao _transactionsDao;
  final SyncQueueDao _syncQueueDao;
  final ApiClient _apiClient;
  final ConnectivityChecker _connectivityChecker;
  final AuthRepositoryInterface _authRepository;
  final _uuid = const Uuid();

  TransactionRepositoryImpl({
    required TransactionsDao transactionsDao,
    required SyncQueueDao syncQueueDao,
    required ApiClient apiClient,
    required ConnectivityChecker connectivityChecker,
    required AuthRepositoryInterface authRepository,
    required String countyId,
  }) : _transactionsDao = transactionsDao,
       _syncQueueDao = syncQueueDao,
       _apiClient = apiClient,
       _connectivityChecker = connectivityChecker,
       _authRepository = authRepository,
       super(countyId: countyId);

  @override
  Future<domain.Transaction> createTransaction({
    required String serviceId,
    required String serviceName,
    required double amount,
    required String paymentMethod,
    String? payerName,
    String? payerPhone,
    String? notes,
  }) async {
    final user = await _authRepository.getCurrentUser();
    if (user == null) {
      throw Exception('User must be authenticated to create a transaction');
    }

    assertSameCounty(user.countyId);

    final wardId = user.wardId?.trim();
    if (wardId == null || wardId.isEmpty) {
      throw StateError(
        'Your account is not assigned to a ward. Contact your administrator before recording collections.',
      );
    }

    final normalizedPaymentMethod = switch (paymentMethod.toLowerCase()) {
      'cash' => 'cash',
      'm-pesa' || 'mpesa' => 'mpesa',
      _ => throw ArgumentError.value(
        paymentMethod,
        'paymentMethod',
        'Choose Cash or M-Pesa.',
      ),
    };

    final clientTransactionId = _uuid.v4();
    final transactionRef = 'TXN-${DateTime.now().millisecondsSinceEpoch}';
    final amountMinor = (amount * 100).round();
    final now = DateTime.now();

    final localTxn = await _transactionsDao.createTransaction(
      clientTransactionId: clientTransactionId,
      transactionRef: transactionRef,
      countyId: user.countyId,
      officerId: user.id,
      wardId: wardId,
      serviceId: serviceId,
      serviceName: serviceName,
      amountMinor: amountMinor,
      paymentMethod: normalizedPaymentMethod,
      paymentStatus: normalizedPaymentMethod == 'cash'
          ? 'completed'
          : 'pending',
      payerName: payerName,
      payerPhone: payerPhone,
      notes: notes,
      recordedAt: now,
    );

    final domainTxn = _transactionsDao.toDomain(localTxn);

    // Queue for sync
    final syncQueueId = _uuid.v4();
    await _syncQueueDao.addToQueue(
      id: syncQueueId,
      transactionId: clientTransactionId,
      payload: jsonEncode(domainTxn.toCreateRequestJson()),
    );

    return domainTxn;
  }

  @override
  Future<domain.Transaction?> getTransactionById(String id) async {
    final localData = await _transactionsDao.getTransactionById(id);
    if (localData != null) {
      return _transactionsDao.toDomain(localData);
    }

    if (await _connectivityChecker.checkConnectivity()) {
      try {
        final response = await _apiClient.get<Map<String, dynamic>>(
          Endpoints.transactionById(id),
        );
        if (response.data != null) {
          return domain.Transaction.fromJson(response.data!);
        }
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<List<domain.Transaction>> getTransactions({
    String? wardId,
    String? serviceId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    final localData = await _transactionsDao.getTransactions(
      wardId: wardId,
      serviceId: serviceId,
      status: status,
      startDate: startDate,
      endDate: endDate,
      limit: limit,
      offset: offset,
    );

    return localData.map(_transactionsDao.toDomain).toList();
  }

  @override
  Future<List<domain.Transaction>> getMyTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    final user = await _authRepository.getCurrentUser();
    return getTransactions(
      wardId: user?.wardId,
      startDate: startDate,
      endDate: endDate,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<List<domain.Transaction>> getUnsyncedTransactions() async {
    final localData = await _transactionsDao.getUnsyncedTransactions();
    return localData.map(_transactionsDao.toDomain).toList();
  }

  @override
  Future<domain.Transaction> updateTransactionStatus({
    required String id,
    required String status,
    String? notes,
  }) async {
    final existingData = await _transactionsDao.getTransactionById(id);
    if (existingData == null) {
      throw Exception('Transaction not found');
    }
    final existingTxn = _transactionsDao.toDomain(existingData);
    assertSameCounty(existingTxn.countyId);

    await _transactionsDao.updateTransactionStatus(
      id: id,
      status: status,
      notes: notes,
    );

    final updatedData = await _transactionsDao.getTransactionById(id);
    if (updatedData == null) {
      throw Exception('Transaction not found after update');
    }

    return _transactionsDao.toDomain(updatedData);
  }

  @override
  Future<void> markAsSynced(String id) async {
    await _transactionsDao.markAsSynced(id);
    await _syncQueueDao.removeByTransactionId(id);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _transactionsDao.deleteTransaction(id);
    await _syncQueueDao.removeByTransactionId(id);
  }

  @override
  Future<List<domain.Transaction>> searchTransactions({
    String? query,
    String? payerName,
    String? payerPhone,
    String? transactionRef,
  }) async {
    final localData = await _transactionsDao.searchTransactions(
      query: query,
      payerName: payerName,
      payerPhone: payerPhone,
      transactionRef: transactionRef,
    );
    return localData.map(_transactionsDao.toDomain).toList();
  }

  @override
  Future<int> getTransactionCount({
    String? wardId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return _transactionsDao.getTransactionCount(
      wardId: wardId,
      status: status,
      startDate: startDate,
      endDate: endDate,
    );
  }

  @override
  Future<double> getTotalRevenue({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return _transactionsDao.getTotalRevenue(
      wardId: wardId,
      startDate: startDate,
      endDate: endDate,
    );
  }

  @override
  Stream<List<domain.Transaction>> watchTransactions({
    String? wardId,
    String? status,
  }) {
    return _transactionsDao
        .watchTransactions(wardId: wardId, status: status)
        .map((list) => list.map(_transactionsDao.toDomain).toList());
  }

  @override
  Stream<int> watchUnsyncedCount() {
    return _transactionsDao.watchUnsyncedCount();
  }
}

// Made with Bob
