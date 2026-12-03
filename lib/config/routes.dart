/// Route name constants for the application
class AppRoutes {
  // Authentication Routes
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';

  // Officer Routes
  static const String officerDashboard = '/officer/dashboard';
  static const String newPayment = '/officer/new-payment';
  static const String paymentMethod = '/officer/payment-method';
  static const String transactionHistory = '/officer/transactions';
  static const String receiptPreview = '/officer/receipt';
  static const String qrScanner = '/officer/qr-scanner';

  // Supervisor Routes
  static const String supervisorDashboard = '/supervisor/dashboard';
  static const String wardPerformance = '/supervisor/ward-performance';
  static const String disputes = '/supervisor/disputes';

  // CFO Routes
  static const String cfoDashboard = '/cfo/dashboard';
  static const String reports = '/cfo/reports';
  static const String analytics = '/cfo/analytics';
  static const String manageServices = '/cfo/services';
  static const String manageOfficers = '/cfo/officers';

  // Shared Routes
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String about = '/about';

  // Initial route based on authentication state
  static const String initial = officerDashboard;
}

/// Route parameters
class RouteParams {
  static const String transactionId = 'transactionId';
  static const String serviceId = 'serviceId';
  static const String wardId = 'wardId';
  static const String userId = 'userId';
  static const String reportType = 'reportType';
}

// Made with Bob
