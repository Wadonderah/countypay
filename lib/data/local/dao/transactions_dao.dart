import 'package:drift/drift.dart';
import '../database.dart';
import '../drift_tables.dart';
import '../../../domain/entities/transaction.dart' as domain;

part 'transactions_dao.g.dart';

/// Data Access Object for Transactions
@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(AppDatabase db) : super(db);

  /// Create a new transaction
  Future<TransactionData> createTransaction({
    required String clientTransactionId,
    required String transactionRef,
    required String countyId,
    required String officerId,
    required String wardId,
    required String serviceId,
    required String serviceName,
    required int amountMinor,
    required String paymentMethod,
    required String paymentStatus,
    String? payerName,
    String? payerPhone,
    String? mpesaReceiptNumber,
    String? notes,
    DateTime? recordedAt,
  }) async {
    final createdAt = recordedAt ?? DateTime.now();
    final transaction = TransactionsCompanion.insert(
      id: clientTransactionId,
      transactionRef: transactionRef,
      countyId: countyId,
      officerId: officerId,
      wardId: wardId,
      serviceId: serviceId,
      serviceName: serviceName,
      amount: amountMinor / 100,
      paymentMethod: paymentMethod,
      status: paymentStatus,
      payerName: Value(payerName),
      payerPhone: Value(payerPhone),
      mpesaReceiptNumber: Value(mpesaReceiptNumber),
      notes: Value(notes),
      isSynced: const Value(false),
      createdAt: createdAt,
    );

    await into(transactions).insert(transaction);
    return (select(
      transactions,
    )..where((t) => t.id.equals(clientTransactionId))).getSingle();
  }

  /// Get transaction by ID
  Future<TransactionData?> getTransactionById(String id) {
    return (select(
      transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Get all transactions with filters
  Future<List<TransactionData>> getTransactions({
    String? wardId,
    String? serviceId,
    String? status,
    String? paymentStatus,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) {
    final query = select(transactions);

    if (wardId != null) {
      query.where((t) => t.wardId.equals(wardId));
    }
    if (serviceId != null) {
      query.where((t) => t.serviceId.equals(serviceId));
    }
    final requestedPaymentStatus = paymentStatus ?? status;
    if (requestedPaymentStatus != null) {
      query.where((t) => t.status.equals(requestedPaymentStatus));
    }
    if (startDate != null) {
      query.where((t) => t.createdAt.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query.where((t) => t.createdAt.isSmallerOrEqualValue(endDate));
    }

    query.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

    if (limit != null) {
      query.limit(limit, offset: offset);
    }

    return query.get();
  }

  /// Get unsynced transactions
  Future<List<TransactionData>> getUnsyncedTransactions() {
    return (select(transactions)
          ..where((t) => t.isSynced.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  /// Update transaction status
  Future<bool> updateTransactionStatus({
    required String id,
    required String status,
    String? notes,
  }) async {
    final rowsAffected = await (update(transactions)
          ..where((t) => t.id.equals(id)))
        .write(
      TransactionsCompanion(
        status: Value(status),
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ),
    );
    return rowsAffected > 0;
  }

  /// Mark transaction as synced
  Future<bool> markAsSynced(String id) async {
    final rowsAffected = await (update(transactions)
          ..where((t) => t.id.equals(id)))
        .write(
      TransactionsCompanion(
        isSynced: const Value(true),
        syncedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
    return rowsAffected > 0;
  }

  /// Delete transaction
  Future<int> deleteTransaction(String id) {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  /// Search transactions
  Future<List<TransactionData>> searchTransactions({
    String? query,
    String? payerName,
    String? payerPhone,
    String? transactionRef,
  }) {
    final searchQuery = select(transactions);

    if (query != null && query.isNotEmpty) {
      searchQuery.where(
        (t) =>
            t.serviceName.contains(query) |
            t.payerName.contains(query) |
            t.payerPhone.contains(query) |
            t.transactionRef.contains(query),
      );
    }
    if (payerName != null) {
      searchQuery.where((t) => t.payerName.contains(payerName));
    }
    if (payerPhone != null) {
      searchQuery.where((t) => t.payerPhone.contains(payerPhone));
    }
    if (transactionRef != null) {
      searchQuery.where((t) => t.transactionRef.contains(transactionRef));
    }

    searchQuery.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

    return searchQuery.get();
  }

  /// Get transaction count
  Future<int> getTransactionCount({
    String? wardId,
    String? status,
    String? paymentStatus,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final query = selectOnly(transactions);
    query.addColumns([transactions.id.count()]);

    if (wardId != null) {
      query.where(transactions.wardId.equals(wardId));
    }
    final requestedPaymentStatus = paymentStatus ?? status;
    if (requestedPaymentStatus != null) {
      query.where(transactions.status.equals(requestedPaymentStatus));
    }
    if (startDate != null) {
      query.where(transactions.createdAt.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query.where(transactions.createdAt.isSmallerOrEqualValue(endDate));
    }

    final result = await query.getSingle();
    return result.read(transactions.id.count()) ?? 0;
  }

  /// Get total revenue
  Future<double> getTotalRevenue({
    String? wardId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final query = selectOnly(transactions);
    query.addColumns([transactions.amount.sum()]);

    query.where(transactions.status.equals('completed'));

    if (wardId != null) {
      query.where(transactions.wardId.equals(wardId));
    }
    if (startDate != null) {
      query.where(transactions.createdAt.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query.where(transactions.createdAt.isSmallerOrEqualValue(endDate));
    }

    final result = await query.getSingle();
    return result.read(transactions.amount.sum()) ?? 0.0;
  }

  /// Watch transactions (stream)
  Stream<List<TransactionData>> watchTransactions({
    String? wardId,
    String? status,
    String? paymentStatus,
  }) {
    final query = select(transactions);

    if (wardId != null) {
      query.where((t) => t.wardId.equals(wardId));
    }
    final requestedPaymentStatus = paymentStatus ?? status;
    if (requestedPaymentStatus != null) {
      query.where((t) => t.status.equals(requestedPaymentStatus));
    }

    query.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

    return query.watch();
  }

  /// Watch unsynced count
  Stream<int> watchUnsyncedCount() {
    final query = selectOnly(transactions);
    query.addColumns([transactions.id.count()]);
    query.where(transactions.isSynced.equals(false));

    return query.watchSingle().map((row) {
      return row.read(transactions.id.count()) ?? 0;
    });
  }

  /// Convert TransactionData to domain Transaction
  domain.Transaction toDomain(TransactionData data) {
    return domain.Transaction(
      id: data.id,
      clientTransactionId: data.id,
      transactionRef: data.transactionRef,
      countyId: data.countyId,
      officerId: data.officerId,
      wardId: data.wardId,
      serviceId: data.serviceId,
      serviceName: data.serviceName,
      amountMinor: (data.amount * 100).round(),
      paymentMethod: data.paymentMethod,
      paymentStatus: data.status,
      syncStatus: data.isSynced ? 'synced' : 'queued',
      payerName: data.payerName,
      payerPhone: data.payerPhone,
      receiptNumber: data.mpesaReceiptNumber,
      notes: data.notes,
      recordedAt: data.createdAt,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
      syncedAt: data.syncedAt,
    );
  }
}

// Made with Bob
