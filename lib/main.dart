import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';

import 'app.dart';
import 'config/environment.dart';
import 'core/di/service_locator.dart';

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
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await Environment.load();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize services
  await _initializeServices();

  // Run app with error handling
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
