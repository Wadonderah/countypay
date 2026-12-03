import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// Opens the SQLite database on native platforms (Android, iOS, Windows, macOS, Linux).
QueryExecutor openDatabaseConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'countypay.db'));
    return NativeDatabase.createInBackground(file, logStatements: false);
  });
}

/// In-memory database for tests on native platforms.
QueryExecutor openInMemoryDatabase() => NativeDatabase.memory();

/// Returns the database file size in bytes on native platforms.
Future<int> getDatabaseFileSize() async {
  final dbFolder = await getApplicationDocumentsDirectory();
  final file = File(p.join(dbFolder.path, 'countypay.db'));
  if (await file.exists()) return file.length();
  return 0;
}
