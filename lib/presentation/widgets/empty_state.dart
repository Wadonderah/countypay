import 'package:flutter/material.dart';

/// Widget to display when a list or content area is empty
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    Key? key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.grey[700],
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Empty state for no transactions
  factory EmptyState.noTransactions({VoidCallback? onCreateTransaction}) {
    return EmptyState(
      icon: Icons.receipt_long_outlined,
      title: 'No Transactions',
      message: 'You haven\'t recorded any transactions yet.',
      actionLabel: onCreateTransaction != null ? 'Create Transaction' : null,
      onAction: onCreateTransaction,
    );
  }

  /// Empty state for no search results
  factory EmptyState.noSearchResults({String? query}) {
    return EmptyState(
      icon: Icons.search_off,
      title: 'No Results Found',
      message: query != null
          ? 'No results found for "$query"'
          : 'Try adjusting your search criteria',
    );
  }

  /// Empty state for no services
  factory EmptyState.noServices({VoidCallback? onAddService}) {
    return EmptyState(
      icon: Icons.category_outlined,
      title: 'No Services',
      message: 'No revenue services have been configured yet.',
      actionLabel: onAddService != null ? 'Add Service' : null,
      onAction: onAddService,
    );
  }

  /// Empty state for no wards
  factory EmptyState.noWards() {
    return const EmptyState(
      icon: Icons.location_city_outlined,
      title: 'No Wards',
      message: 'No wards have been configured for this county.',
    );
  }

  /// Empty state for offline mode
  factory EmptyState.offline() {
    return const EmptyState(
      icon: Icons.cloud_off,
      title: 'You\'re Offline',
      message: 'Connect to the internet to view this content.',
    );
  }

  /// Empty state for error
  factory EmptyState.error({String? message, VoidCallback? onRetry}) {
    return EmptyState(
      icon: Icons.error_outline,
      title: 'Something Went Wrong',
      message: message ?? 'An error occurred while loading data.',
      actionLabel: onRetry != null ? 'Retry' : null,
      onAction: onRetry,
    );
  }

  /// Empty state for no data
  factory EmptyState.noData({String? message}) {
    return EmptyState(
      icon: Icons.inbox_outlined,
      title: 'No Data',
      message: message ?? 'There is no data to display.',
    );
  }
}

// Made with Bob
