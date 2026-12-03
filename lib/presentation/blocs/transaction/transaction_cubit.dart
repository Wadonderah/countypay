import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/transaction_repository_interface.dart';
import '../../../domain/entities/transaction.dart';
import 'transaction_state.dart';

class TransactionCubit extends Cubit<TransactionState> {
  final TransactionRepositoryInterface _transactionRepository;
  StreamSubscription<List<Transaction>>? _transactionsSubscription;
  StreamSubscription<int>? _unsyncedCountSubscription;

  TransactionCubit({
    required TransactionRepositoryInterface transactionRepository,
  }) : _transactionRepository = transactionRepository,
       super(const TransactionInitial());

  @override
  Future<void> close() {
    _transactionsSubscription?.cancel();
    _unsyncedCountSubscription?.cancel();
    return super.close();
  }

  /// Create a new transaction
  Future<void> createTransaction({
    required String serviceId,
    required String serviceName,
    required double amount,
    required String paymentMethod,
    String? payerName,
    String? payerPhone,
    String? notes,
  }) async {
    try {
      emit(const TransactionLoading());

      final transaction = await _transactionRepository.createTransaction(
        serviceId: serviceId,
        serviceName: serviceName,
        amount: amount,
        paymentMethod: paymentMethod,
        payerName: payerName,
        payerPhone: payerPhone,
        notes: notes,
      );

      emit(TransactionCreated(transaction));
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Get all transactions with filters
  Future<void> getTransactions({
    String? wardId,
    String? serviceId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    try {
      emit(const TransactionLoading());

      final transactions = await _transactionRepository.getTransactions(
        wardId: wardId,
        serviceId: serviceId,
        status: status,
        startDate: startDate,
        endDate: endDate,
        limit: limit,
        offset: offset,
      );

      final totalCount = await _transactionRepository.getTransactionCount(
        wardId: wardId,
        status: status,
        startDate: startDate,
        endDate: endDate,
      );

      final hasMore = limit != null && transactions.length >= limit;

      emit(
        TransactionLoaded(
          transactions: transactions,
          totalCount: totalCount,
          hasMore: hasMore,
        ),
      );
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Get transactions for current user
  Future<void> getMyTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    try {
      emit(const TransactionLoading());

      final transactions = await _transactionRepository.getMyTransactions(
        startDate: startDate,
        endDate: endDate,
        limit: limit,
        offset: offset,
      );

      final totalCount = transactions.length;
      final hasMore = limit != null && transactions.length >= limit;

      emit(
        TransactionLoaded(
          transactions: transactions,
          totalCount: totalCount,
          hasMore: hasMore,
        ),
      );
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Get transaction by ID
  Future<void> getTransactionById(String id) async {
    try {
      emit(const TransactionLoading());

      final transaction = await _transactionRepository.getTransactionById(id);

      if (transaction != null) {
        emit(TransactionLoaded(transactions: [transaction], totalCount: 1));
      } else {
        emit(const TransactionError('Transaction not found'));
      }
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Update transaction status
  Future<void> updateTransactionStatus({
    required String id,
    required String status,
    String? notes,
  }) async {
    try {
      final transaction = await _transactionRepository.updateTransactionStatus(
        id: id,
        status: status,
        notes: notes,
      );

      emit(TransactionUpdated(transaction));
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Delete transaction
  Future<void> deleteTransaction(String id) async {
    try {
      await _transactionRepository.deleteTransaction(id);
      emit(TransactionDeleted(id));
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Search transactions
  Future<void> searchTransactions({
    String? query,
    String? payerName,
    String? payerPhone,
    String? transactionRef,
  }) async {
    try {
      emit(const TransactionLoading());

      final results = await _transactionRepository.searchTransactions(
        query: query,
        payerName: payerName,
        payerPhone: payerPhone,
        transactionRef: transactionRef,
      );

      emit(TransactionSearchResults(results: results, query: query ?? ''));
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Get transaction statistics
  Future<void> getTransactionStats({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final totalCount = await _transactionRepository.getTransactionCount(
        wardId: wardId,
        startDate: startDate,
        endDate: endDate,
      );

      final totalRevenue = await _transactionRepository.getTotalRevenue(
        wardId: wardId,
        startDate: startDate,
        endDate: endDate,
      );

      final unsyncedTransactions = await _transactionRepository
          .getUnsyncedTransactions();

      emit(
        TransactionStats(
          totalCount: totalCount,
          totalRevenue: totalRevenue,
          unsyncedCount: unsyncedTransactions.length,
        ),
      );
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Watch transactions in real-time
  void watchTransactions({String? wardId, String? status}) {
    _transactionsSubscription?.cancel();
    _transactionsSubscription = _transactionRepository
        .watchTransactions(wardId: wardId, status: status)
        .listen(
          (transactions) {
            emit(
              TransactionLoaded(
                transactions: transactions,
                totalCount: transactions.length,
              ),
            );
          },
          onError: (error) {
            emit(TransactionError(error.toString()));
          },
        );
  }

  /// Watch unsynced transaction count
  void watchUnsyncedCount() {
    _unsyncedCountSubscription?.cancel();
    _unsyncedCountSubscription = _transactionRepository
        .watchUnsyncedCount()
        .listen(
          (count) {
            // Emit current state with updated unsynced count
            final currentState = state;
            if (currentState is TransactionStats) {
              emit(
                TransactionStats(
                  totalCount: currentState.totalCount,
                  totalRevenue: currentState.totalRevenue,
                  unsyncedCount: count,
                ),
              );
            }
          },
          onError: (error) {
            emit(TransactionError(error.toString()));
          },
        );
  }

  /// Load more transactions (pagination)
  Future<void> loadMoreTransactions({
    String? wardId,
    String? serviceId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    required int offset,
    int limit = 20,
  }) async {
    try {
      final currentState = state;
      if (currentState is! TransactionLoaded) return;

      final moreTransactions = await _transactionRepository.getTransactions(
        wardId: wardId,
        serviceId: serviceId,
        status: status,
        startDate: startDate,
        endDate: endDate,
        limit: limit,
        offset: offset,
      );

      final allTransactions = [
        ...currentState.transactions,
        ...moreTransactions,
      ];

      final hasMore = moreTransactions.length >= limit;

      emit(
        TransactionLoaded(
          transactions: allTransactions,
          totalCount: currentState.totalCount,
          hasMore: hasMore,
        ),
      );
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  /// Refresh transactions
  Future<void> refreshTransactions({
    String? wardId,
    String? serviceId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await getTransactions(
      wardId: wardId,
      serviceId: serviceId,
      status: status,
      startDate: startDate,
      endDate: endDate,
    );
  }
}

// Made with Bob
