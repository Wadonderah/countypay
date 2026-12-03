import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;

// Conditional imports for different platforms
import 'database_connection_native.dart'
    if (dart.library.html) 'database_connection_web.dart';

import 'drift_tables.dart';
import 'dao/transactions_dao.dart';
import 'dao/sync_queue_dao.dart';
import 'dao/revenue_services_dao.dart';

part 'database.g.dart';

/// Main database class for the County Revenue Collection System
/// Uses Drift for offline-first data persistence
@DriftDatabase(
  tables: [Transactions, SyncQueue, RevenueServices, Wards, Users],
  daos: [TransactionsDao, SyncQueueDao, RevenueServicesDao],
)
class AppDatabase extends _$AppDatabase {
  /// Default constructor
  AppDatabase() : super(_openConnection());

  /// Constructor for testing with in-memory database
  AppDatabase.inMemory() : super(openInMemoryDatabase());

  /// Constructor with custom query executor
  AppDatabase.withExecutor(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _createIndexes();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // v2 adds query indexes only; table data and column layouts remain
        // unchanged, so existing offline collections are preserved in place.
        if (from < 2) await _createIndexes();
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
        await _createIndexes();
      },
    );
  }

  Future<void> _createIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_transactions_county_created ON transactions(county_id, created_at DESC)',
      'CREATE INDEX IF NOT EXISTS idx_transactions_ward_created ON transactions(ward_id, created_at DESC)',
      'CREATE INDEX IF NOT EXISTS idx_transactions_officer_created ON transactions(officer_id, created_at DESC)',
      'CREATE INDEX IF NOT EXISTS idx_transactions_status ON transactions(status)',
      'CREATE INDEX IF NOT EXISTS idx_transactions_status_created ON transactions(status, created_at DESC)',
      'CREATE INDEX IF NOT EXISTS idx_transactions_is_synced ON transactions(is_synced)',
      'CREATE INDEX IF NOT EXISTS idx_sync_queue_transaction_id ON sync_queue(transaction_id)',
      'CREATE INDEX IF NOT EXISTS idx_sync_queue_status ON sync_queue(status)',
      'CREATE INDEX IF NOT EXISTS idx_sync_queue_status_created ON sync_queue(status, created_at ASC)',
      'CREATE INDEX IF NOT EXISTS idx_revenue_services_county_id ON revenue_services(county_id)',
      'CREATE INDEX IF NOT EXISTS idx_revenue_services_service_type ON revenue_services(service_type)',
      'CREATE INDEX IF NOT EXISTS idx_revenue_services_is_active ON revenue_services(is_active)',
      'CREATE INDEX IF NOT EXISTS idx_wards_county_id ON wards(county_id)',
      'CREATE INDEX IF NOT EXISTS idx_wards_code ON wards(code)',
      'CREATE INDEX IF NOT EXISTS idx_wards_is_active ON wards(is_active)',
      'CREATE INDEX IF NOT EXISTS idx_users_county_id ON users(county_id)',
      'CREATE INDEX IF NOT EXISTS idx_users_ward_id ON users(ward_id)',
      'CREATE INDEX IF NOT EXISTS idx_users_email ON users(email)',
    ];
    for (final statement in statements) {
      await customStatement(statement);
    }
  }

  /// Close the database connection
  Future<void> closeDb() async {
    await close();
  }

  /// Clear all data (for testing or logout)
  Future<void> clearAllData() async {
    await transaction(() async {
      await delete(transactions).go();
      await delete(syncQueue).go();
      await delete(revenueServices).go();
      await delete(wards).go();
      await delete(users).go();
    });
  }

  /// Get database size in bytes
  Future<int> getDatabaseSize() async {
    if (kIsWeb) return 0;
    return getDatabaseFileSize();
  }

  /// Vacuum database to reclaim space
  Future<void> vacuumDatabase() async {
    await customStatement('VACUUM');
  }
}

/// Open database connection
QueryExecutor _openConnection() {
  return openDatabaseConnection();
}

// Made with Bob
