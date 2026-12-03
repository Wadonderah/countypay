import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:logger/logger.dart';

import 'app.dart';
import 'config/environment.dart';
import 'core/di/service_locator.dart';
// sqlite3_flutter_libs is native-only; stub it out on web.
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart'
    if (dart.library.html) 'package:countypay/shims/sqlite3_flutter_libs_stub.dart';

/// Global logger instance
final logger = Logger(
  printer: PrettyPrinter(
    methodCount: 0,
    errorMethodCount: 5,
    lineLength: 50,
    colors: true,
    printEmojis: true,
  ),
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Apply sqlite3 workaround on old Android versions before opening any DB.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
  }

  await Environment.load();
  await _initializeServices();
  runApp(const CountyPayApp());
}

/// Initialize all required services
Future<void> _initializeServices() async {
  try {
    logger.i('Initializing services...');

    await ServiceLocator.instance.initialize();

    logger.i('Services initialized successfully');
  } catch (e, stackTrace) {
    logger.e('Failed to initialize services', error: e, stackTrace: stackTrace);
    // Continue anyway - app will handle missing services gracefully
  }
}

// Made with Bob
