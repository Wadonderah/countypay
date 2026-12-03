/// Non-secret client configuration supplied at build time with --dart-define.
/// Never put API credentials or private keys in a Flutter build.
class Environment {
  static const _environment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'development',
  );
  static const _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000/api',
  );
  static const _websocketUrl = String.fromEnvironment(
    'WEBSOCKET_URL',
    defaultValue: 'http://localhost:3000',
  );
  static const _appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'CountyPay',
  );
  static const _appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );
  static const _enableOfflineMode = bool.fromEnvironment(
    'ENABLE_OFFLINE_MODE',
    defaultValue: true,
  );
  static const _enableBiometricAuth = bool.fromEnvironment(
    'ENABLE_BIOMETRIC_AUTH',
    defaultValue: false,
  );
  static const _enableAnalytics = bool.fromEnvironment(
    'ENABLE_ANALYTICS',
    defaultValue: false,
  );
  static const _logLevel = String.fromEnvironment(
    'LOG_LEVEL',
    defaultValue: 'info',
  );

  /// Kept asynchronous so startup can preserve its existing initialization flow.
  static Future<void> load() async {}

  static String get environment => _environment;
  static bool get isDevelopment => environment == 'development';
  static bool get isProduction => environment == 'production';
  static String get apiBaseUrl => _apiBaseUrl;
  static String get websocketUrl => _websocketUrl;
  static String get wsBaseUrl => websocketUrl;
  static String get appName => _appName;
  static String get appVersion => _appVersion;
  static bool get enableOfflineMode => _enableOfflineMode;
  static bool get enableBiometricAuth => _enableBiometricAuth;
  static bool get enableAnalytics => _enableAnalytics;
  static String get logLevel => _logLevel;
}
