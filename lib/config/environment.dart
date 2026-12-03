import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment configuration
class Environment {
  /// Load environment variables
  static Future<void> load() async {
    await dotenv.load(fileName: '.env');
  }

  /// Get environment name
  static String get environment =>
      dotenv.get('ENVIRONMENT', fallback: 'development');

  /// Check if running in development
  static bool get isDevelopment => environment == 'development';

  /// Check if running in production
  static bool get isProduction => environment == 'production';

  /// API base URL
  static String get apiBaseUrl =>
      dotenv.get('API_BASE_URL', fallback: 'http://localhost:3000/api');

  /// WebSocket URL
  static String get websocketUrl =>
      dotenv.get('WEBSOCKET_URL', fallback: 'http://localhost:3000');

  /// WebSocket base URL (alias for compatibility)
  static String get wsBaseUrl => websocketUrl;

  /// App name
  static String get appName => dotenv.get('APP_NAME', fallback: 'CountyPay');

  /// App version
  static String get appVersion => dotenv.get('APP_VERSION', fallback: '1.0.0');

  /// Enable offline mode
  static bool get enableOfflineMode =>
      dotenv.get('ENABLE_OFFLINE_MODE', fallback: 'true') == 'true';

  /// Enable biometric authentication
  static bool get enableBiometricAuth =>
      dotenv.get('ENABLE_BIOMETRIC_AUTH', fallback: 'false') == 'true';

  /// Enable analytics
  static bool get enableAnalytics =>
      dotenv.get('ENABLE_ANALYTICS', fallback: 'false') == 'true';

  /// Log level
  static String get logLevel => dotenv.get('LOG_LEVEL', fallback: 'info');
}

// Made with Bob
