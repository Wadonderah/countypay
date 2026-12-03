/// Application constants
class AppConstants {
  AppConstants._();

  // App info
  static const String appName = 'County Revenue Collection';
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';

  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  // Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration syncTimeout = Duration(minutes: 5);
  static const Duration connectionTimeout = Duration(seconds: 30);

  // Retry
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);

  // Cache
  static const Duration cacheExpiry = Duration(hours: 24);
  static const int maxCacheSize = 50 * 1024 * 1024; // 50 MB

  // Database
  static const String databaseName = 'countypay.db';
  static const int databaseVersion = 1;

  // Sync
  static const Duration syncInterval = Duration(minutes: 15);
  static const int maxSyncBatchSize = 50;

  // UI
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration snackbarDuration = Duration(seconds: 3);
  static const Duration toastDuration = Duration(seconds: 2);

  // Validation
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int minPhoneLength = 10;
  static const int maxPhoneLength = 15;

  // Currency
  static const String currencySymbol = 'KES';
  static const String currencyCode = 'KES';
  static const int currencyDecimals = 2;

  // Date formats
  static const String dateFormat = 'dd/MM/yyyy';
  static const String timeFormat = 'HH:mm';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
  static const String apiDateFormat = 'yyyy-MM-dd';
  static const String apiDateTimeFormat = 'yyyy-MM-ddTHH:mm:ss.SSSZ';

  // Roles
  static const String roleOfficer = 'officer';
  static const String roleSupervisor = 'supervisor';
  static const String roleCFO = 'cfo';

  // Transaction statuses
  static const String statusPending = 'pending';
  static const String statusCompleted = 'completed';
  static const String statusFailed = 'failed';
  static const String statusDisputed = 'disputed';

  // Payment methods
  static const String paymentMpesa = 'mpesa';
  static const String paymentCash = 'cash';
  static const String paymentCard = 'card';

  // Sync statuses
  static const String syncStatusPending = 'pending';
  static const String syncStatusSyncing = 'syncing';
  static const String syncStatusSynced = 'synced';
  static const String syncStatusFailed = 'failed';

  // Service types
  static const String serviceTypeParking = 'parking';
  static const String serviceTypeMarket = 'market';
  static const String serviceTypeBusinessPermit = 'business_permit';
  static const String serviceTypeLandRates = 'land_rates';
  static const String serviceTypeOther = 'other';

  // Error messages
  static const String errorGeneric = 'An error occurred. Please try again.';
  static const String errorNetwork =
      'No internet connection. Please check your network.';
  static const String errorTimeout = 'Request timed out. Please try again.';
  static const String errorUnauthorized =
      'Session expired. Please login again.';
  static const String errorForbidden =
      'You do not have permission to perform this action.';
  static const String errorNotFound = 'Resource not found.';
  static const String errorValidation =
      'Please check your input and try again.';

  // Success messages
  static const String successLogin = 'Login successful';
  static const String successLogout = 'Logout successful';
  static const String successTransactionCreated =
      'Transaction created successfully';
  static const String successTransactionUpdated =
      'Transaction updated successfully';
  static const String successSyncCompleted = 'Sync completed successfully';

  // Regex patterns
  static const String emailPattern = r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$';
  static const String phonePattern = r'^\+?[0-9]{10,15}$';
  static const String passwordPattern =
      r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*#?&]{8,}$';

  // Storage keys
  static const String keyAccessToken = 'access_token';
  static const String keyRefreshToken = 'refresh_token';
  static const String keyUserId = 'user_id';
  static const String keyCountyId = 'county_id';
  static const String keyWardId = 'ward_id';
  static const String keyThemeMode = 'theme_mode';
  static const String keyLanguage = 'language';
  static const String keyLastSyncTime = 'last_sync_time';

  // WebSocket events
  static const String wsEventConnect = 'connect';
  static const String wsEventDisconnect = 'disconnect';
  static const String wsEventError = 'error';
  static const String wsEventTransactionCreated = 'transaction_created';
  static const String wsEventTransactionUpdated = 'transaction_updated';
  static const String wsEventSyncStatus = 'sync_status';
  static const String wsEventDashboardUpdate = 'dashboard_update';
}

// Made with Bob
