import 'package:equatable/equatable.dart';
import '../../../domain/entities/transaction.dart';

abstract class TransactionState extends Equatable {
  const TransactionState();

  @override
  List<Object?> get props => [];
}

class TransactionInitial extends TransactionState {
  const TransactionInitial();
}

class TransactionLoading extends TransactionState {
  const TransactionLoading();
}

class TransactionLoaded extends TransactionState {
  final List<Transaction> transactions;
  final int totalCount;
  final bool hasMore;

  const TransactionLoaded({
    required this.transactions,
    required this.totalCount,
    this.hasMore = false,
  });

  @override
  List<Object?> get props => [transactions, totalCount, hasMore];
}

class TransactionCreated extends TransactionState {
  final Transaction transaction;

  const TransactionCreated(this.transaction);

  @override
  List<Object?> get props => [transaction];
}

class TransactionUpdated extends TransactionState {
  final Transaction transaction;

  const TransactionUpdated(this.transaction);

  @override
  List<Object?> get props => [transaction];
}

class TransactionDeleted extends TransactionState {
  final String transactionId;

  const TransactionDeleted(this.transactionId);

  @override
  List<Object?> get props => [transactionId];
}

class TransactionError extends TransactionState {
  final String message;

  const TransactionError(this.message);

  @override
  List<Object?> get props => [message];
}

class TransactionSearchResults extends TransactionState {
  final List<Transaction> results;
  final String query;

  const TransactionSearchResults({required this.results, required this.query});

  @override
  List<Object?> get props => [results, query];
}

class TransactionStats extends TransactionState {
  final int totalCount;
  final double totalRevenue;
  final int unsyncedCount;

  const TransactionStats({
    required this.totalCount,
    required this.totalRevenue,
    required this.unsyncedCount,
  });

  @override
  List<Object?> get props => [totalCount, totalRevenue, unsyncedCount];
}

// Made with Bob
