import '../entities/transaction.dart';

/// Transaction repository interface
/// Defines contract for transaction operations
abstract class TransactionRepositoryInterface {
  /// Create a new transaction
  /// Saves locally first, then syncs to server when online
  Future<Transaction> createTransaction({
    required String serviceId,
    required String serviceName,
    required double amount,
    required String paymentMethod,
    String? payerName,
    String? payerPhone,
    String? notes,
  });

  /// Get transaction by ID
  /// Checks local database first, then remote if not found
  Future<Transaction?> getTransactionById(String id);

  /// Get all transactions with optional filters
  Future<List<Transaction>> getTransactions({
    String? wardId,
    String? serviceId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  });

  /// Get transactions for current user/officer
  Future<List<Transaction>> getMyTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  });

  /// Get unsynced transactions
  /// Returns transactions that haven't been synced to server
  Future<List<Transaction>> getUnsyncedTransactions();

  /// Update transaction status
  Future<Transaction> updateTransactionStatus({
    required String id,
    required String status,
    String? notes,
  });

  /// Mark transaction as synced
  Future<void> markAsSynced(String id);

  /// Delete transaction (soft delete)
  Future<void> deleteTransaction(String id);

  /// Search transactions
  Future<List<Transaction>> searchTransactions({
    String? query,
    String? payerName,
    String? payerPhone,
    String? transactionRef,
  });

  /// Get transaction count
  Future<int> getTransactionCount({
    String? wardId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Get total revenue
  Future<double> getTotalRevenue({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Stream of transactions (for real-time updates)
  Stream<List<Transaction>> watchTransactions({String? wardId, String? status});

  /// Stream of unsynced transaction count
  Stream<int> watchUnsyncedCount();
}

// Made with Bob
