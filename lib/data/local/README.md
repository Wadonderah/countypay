# Local Storage - Drift Database

This directory contains the local database implementation using Drift (formerly Moor), a reactive persistence library for Flutter and Dart.

## Overview

Drift currently provides local tables and DAOs for the offline-first design. Repository implementations and startup wiring are not complete, so the app is not yet production-ready for offline collection.

## Architecture

### Database Structure
- **database.dart** - Main database class that ties everything together
- **drift_tables.dart** - Table definitions matching backend schema
- **dao/** - Data Access Objects for each entity
- **migrations/** - Reserved for forward-only schema migrations

The current schema is version 1 and still stores transaction/service amounts as
floating-point values and payment/sync state in legacy columns. The domain
entities now expose integer `amountMinor`, `paymentStatus`, `syncStatus`, and a
stable client transaction UUID, with a compatibility mapping at the DAO edge.
The durable local schema migration and backfill belong to Step 4 of
`PRODUCTION_READINESS_PLAN.md`; do not change the table version without an
upgrade path that preserves queued transactions.

## Tables

### Transactions Table
Stores all revenue collection transactions with the following fields:
- `id` - Unique identifier (UUID)
- `transaction_ref` - Human-readable reference number
- `county_id` - County isolation field
- `officer_id` - Officer who created the transaction
- `ward_id` - Ward where transaction occurred
- `service_id` - Revenue service being paid for
- `service_name` - Cached service name
- `amount` - Transaction amount
- `payment_method` - Payment method (mpesa, cash, card)
- `status` - Transaction status (pending, completed, failed, disputed)
- `payer_name` - Optional payer name
- `payer_phone` - Optional payer phone
- `mpesa_receipt_number` - M-Pesa receipt if applicable
- `notes` - Optional notes
- `is_synced` - Whether synced to server
- `created_at` - Creation timestamp
- `updated_at` - Last update timestamp
- `synced_at` - Last sync timestamp

### Sync Queue Table
Manages offline sync operations:
- `id` - Unique identifier
- `transaction_id` - Reference to transaction
- `payload` - JSON payload to sync
- `retry_count` - Number of sync attempts
- `status` - Queue status (pending, syncing, failed, synced)
- `error_message` - Error details if failed
- `created_at` - Creation timestamp
- `last_attempt_at` - Last sync attempt timestamp

### Revenue Services Table
Cached revenue services:
- `id` - Unique identifier
- `county_id` - County isolation field
- `name` - Service name
- `description` - Service description
- `amount` - Service amount
- `service_type` - Service category
- `is_active` - Whether service is active
- `created_at` - Creation timestamp
- `updated_at` - Last update timestamp

### Wards Table
Cached ward data:
- `id` - Unique identifier
- `county_id` - County isolation field
- `name` - Ward name
- `code` - Ward code
- `is_active` - Whether ward is active
- `created_at` - Creation timestamp
- `updated_at` - Last update timestamp

## Data Access Objects (DAOs)

### TransactionsDao
Handles all transaction-related database operations:
- CRUD operations
- Filtering by date, ward, status
- Unsynced transaction queries
- Revenue calculations
- Real-time streams

### SyncQueueDao
Manages sync queue operations:
- Add/remove items from queue
- Update sync status
- Retry failed syncs
- Query pending/failed items

### RevenueServicesDao
Manages revenue services cache:
- CRUD operations
- Search and filter
- Real-time streams

## Planned Offline-First Strategy

1. Write collected transactions to the local database first.
2. Keep each request in the sync queue with the same client UUID on retries.
3. Read local data immediately and refresh server-owned catalogs in background.
4. Let the server own payment outcomes; sync state must not overwrite them.
5. Resolve catalog/tariff conflicts explicitly instead of silently changing a queued transaction.

## Usage Example

```dart
// Get database instance
final database = AppDatabase();

// Access DAOs
final transactionsDao = database.transactionsDao;
final syncQueueDao = database.syncQueueDao;

// Create transaction (DAO-level illustration; repository wiring is pending)
final transaction = await transactionsDao.createTransaction(
  clientTransactionId: transactionUuid,
  transactionRef: transactionReference,
  countyId: countyId,
  officerId: officerId,
  wardId: wardId,
  serviceId: 'service-123',
  serviceName: 'Parking fee',
  amountMinor: 50000,
  paymentMethod: 'mpesa',
  paymentStatus: 'pending',
);

// Add to sync queue
await syncQueueDao.addToQueue(transaction);

// Watch unsynced count
syncQueueDao.watchUnsyncedCount().listen((count) {
  print('Unsynced transactions: $count');
});
```

## Migrations

Database migrations are handled automatically by Drift. When the schema version changes:
1. Create a new migration file in `migrations/`
2. Implement the migration logic
3. Update the schema version in `database.dart`

## Performance Considerations

- Indexes on frequently queried fields (county_id, ward_id, created_at)
- Batch operations for bulk inserts
- Lazy loading for large result sets
- Efficient queries with proper WHERE clauses

## Testing

Local database can be tested with in-memory database:

```dart
final database = AppDatabase.inMemory();
// Run tests
await database.close();
```

## References

- [Drift Documentation](https://drift.simonbinder.eu/)
- [Offline-First Architecture](../../docs/architecture/offline_sync_design.md)
