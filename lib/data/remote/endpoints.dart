/// API endpoint constants
/// All backend API endpoints are defined here
class Endpoints {
  Endpoints._();

  // Base paths
  static const String api = '/api';

  // Authentication endpoints
  static const String auth = '$api/auth';
  static const String login = '$auth/login';
  static const String register = '$auth/register';
  static const String refreshToken = '$auth/refresh';
  static const String logout = '$auth/logout';
  static const String forgotPassword = '$auth/forgot-password';
  static const String resetPassword = '$auth/password-reset';
  static const String changePassword = '$auth/change-password';
  static const String profile = '$auth/me';

  // Transaction endpoints
  static const String transactions = '$api/transactions';

  /// Get transaction by ID
  static String transactionById(String id) => '$transactions/$id';

  // Dashboard endpoints
  static const String dashboard = '$api/dashboard';
  static const String dashboardSummary = '$dashboard/summary';
  static const String revenueChart = '$dashboard/revenue-chart';
  static const String wardPerformance = '$dashboard/ward-performance';
  static const String serviceBreakdown = '$dashboard/service-breakdown';

  // Sync endpoints
  static const String sync = '$api/sync';
  static const String syncBatch = '$sync/batch';
  static const String syncStatus = '$sync/queue';

  // Revenue service endpoints
  static const String services = '$api/services';

  /// Get service by ID
  static String serviceById(String id) => '$services/$id';

  // Ward endpoints
  static const String wards = '$api/wards';

  /// Get ward by ID
  static String wardById(String id) => '$wards/$id';

  // User management endpoints (CFO only)
  static const String users = '$api/users';

  /// Get user by ID
  static String userById(String id) => '$users/$id';

  // M-Pesa endpoints
  static const String mpesa = '$api/mpesa';
  static const String mpesaStatus = '$mpesa/status';
  static const String mpesaStkPush = '$mpesa/stk-push';
  static const String mpesaCallback = '$mpesa/callback';
  static const String mpesaQuery = '$mpesa/query';

  // Report endpoints
  static const String reports = '$api/reports';
  static const String dailyReport = '$reports/daily';
  static const String weeklyReport = '$reports/weekly';
  static const String monthlyReport = '$reports/monthly';
  static const String customReport = '$reports/custom';
  static const String exportReport = '$reports/export';

  // County endpoints
  static const String counties = '$api/counties';

  /// Get county by ID
  static String countyById(String id) => '$counties/$id';

  // WebSocket events
  static const String wsTransactionCreated = 'transaction_created';
  static const String wsTransactionUpdated = 'transaction_updated';
  static const String wsSyncStatus = 'sync_status';
  static const String wsDashboardUpdate = 'dashboard_update';
  static const String wsJoinCountyRoom = 'join_county_room';
  static const String wsLeaveCountyRoom = 'leave_county_room';
  static const String wsConnect = 'connect';
  static const String wsDisconnect = 'disconnect';
  static const String wsError = 'error';
}

/// Query parameter keys
class QueryParams {
  QueryParams._();

  // Pagination
  static const String limit = 'limit';
  static const String offset = 'offset';
  static const String page = 'page';
  static const String perPage = 'per_page';

  // Filtering
  static const String wardId = 'wardId';
  static const String serviceId = 'serviceId';
  static const String paymentStatus = 'paymentStatus';
  static const String startDate = 'startDate';
  static const String endDate = 'endDate';
  static const String paymentMethod = 'paymentMethod';
  static const String officerId = 'officerId';

  // Sorting
  static const String sortBy = 'sort_by';
  static const String sortOrder = 'sort_order';

  // Search
  static const String query = 'query';
  static const String search = 'search';

  // Filters
  static const String activeOnly = 'active_only';
  static const String syncedOnly = 'synced_only';
  static const String unsyncedOnly = 'unsynced_only';
}

/// HTTP headers
class Headers {
  Headers._();

  static const String authorization = 'Authorization';
  static const String contentType = 'Content-Type';
  static const String accept = 'Accept';
  static const String userAgent = 'User-Agent';
  static const String acceptLanguage = 'Accept-Language';
  static const String cacheControl = 'Cache-Control';
  static const String ifNoneMatch = 'If-None-Match';
  static const String etag = 'ETag';

  // Custom headers
  static const String countyId = 'X-County-Id';
  static const String wardId = 'X-Ward-Id';
  static const String deviceId = 'X-Device-Id';
  static const String appVersion = 'X-App-Version';
}

/// Content types
class ContentTypes {
  ContentTypes._();

  static const String json = 'application/json';
  static const String formUrlEncoded = 'application/x-www-form-urlencoded';
  static const String multipartFormData = 'multipart/form-data';
  static const String pdf = 'application/pdf';
  static const String csv = 'text/csv';
}

/// HTTP status codes
class StatusCodes {
  StatusCodes._();

  // Success
  static const int ok = 200;
  static const int created = 201;
  static const int accepted = 202;
  static const int noContent = 204;

  // Client errors
  static const int badRequest = 400;
  static const int unauthorized = 401;
  static const int forbidden = 403;
  static const int notFound = 404;
  static const int conflict = 409;
  static const int unprocessableEntity = 422;
  static const int tooManyRequests = 429;

  // Server errors
  static const int internalServerError = 500;
  static const int badGateway = 502;
  static const int serviceUnavailable = 503;
  static const int gatewayTimeout = 504;
}

// Made with Bob
