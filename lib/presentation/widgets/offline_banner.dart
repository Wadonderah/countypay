import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/network/connectivity_checker.dart';
import '../blocs/sync/sync_cubit.dart';
import '../blocs/sync/sync_state.dart';

/// Banner that shows when the app is offline
/// Displays sync status and pending transaction count
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: ConnectivityChecker().onConnectivityChanged,
      builder: (context, snapshot) {
        final isOnline = snapshot.data ?? true;

        if (isOnline) {
          return const SizedBox.shrink();
        }

        return BlocBuilder<SyncCubit, SyncState>(
          builder: (context, syncState) {
            int pendingCount = 0;

            if (syncState is SyncIdle) {
              pendingCount = syncState.queueStatus.pendingCount;
            } else if (syncState is SyncQueueLoaded) {
              pendingCount = syncState.status.pendingCount;
            }

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                border: Border(
                  bottom: BorderSide(color: Colors.orange.shade300, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_off,
                    color: Colors.orange.shade800,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'You are offline',
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (pendingCount > 0) ...[
                          const SizedBox(height: 2),
                          Text(
                            '$pendingCount transaction${pendingCount == 1 ? '' : 's'} pending sync',
                            style: TextStyle(
                              color: Colors.orange.shade800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (pendingCount > 0)
                    TextButton(
                      onPressed: () {
                        // Show sync queue details
                        _showSyncQueueDialog(context);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.orange.shade900,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('View'),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSyncQueueDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pending Transactions'),
        content: BlocBuilder<SyncCubit, SyncState>(
          builder: (context, state) {
            if (state is SyncIdle) {
              return Text(
                '${state.queueStatus.pendingCount} transactions will be synced when you\'re back online.',
              );
            }
            return const Text('Loading...');
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Compact version for use in app bars
class OfflineBadge extends StatelessWidget {
  const OfflineBadge({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: ConnectivityChecker().onConnectivityChanged,
      builder: (context, snapshot) {
        final isOnline = snapshot.data ?? true;

        if (isOnline) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.orange,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.cloud_off, color: Colors.white, size: 14),
              SizedBox(width: 4),
              Text(
                'Offline',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Made with Bob
