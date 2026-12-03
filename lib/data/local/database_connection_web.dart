import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Opens the SQLite database on the web platform using IndexedDB via WebAssembly.
QueryExecutor openDatabaseConnection() {
  return LazyDatabase(() async {
    // Use drift's wasm backend for web. This stores data in IndexedDB.
    final result = await WasmDatabase.open(
      databaseName: 'countypay.db',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );

    if (result.missingFeatures.isNotEmpty) {
      // Handle browser compatibility issues gracefully
      // For now, we'll continue anyway
      print('Warning: Browser missing features: ${result.missingFeatures}');
    }

    return result.resolvedExecutor;
  });
}

/// In-memory database for tests on web.
QueryExecutor openInMemoryDatabase() {
  return LazyDatabase(() async {
    final result = await WasmDatabase.open(
      databaseName: ':memory:',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );
    return result.resolvedExecutor;
  });
}

/// Returns 0 on web since database is stored in IndexedDB, not as a file.
Future<int> getDatabaseFileSize() async => 0;
