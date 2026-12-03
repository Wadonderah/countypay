import '../../data/local/dao/revenue_services_dao.dart';
import '../../data/local/dao/sync_queue_dao.dart';
import '../../data/local/dao/transactions_dao.dart';
import '../../data/local/database.dart';
import '../../data/remote/api_client.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../../data/repositories/mpesa_repository_impl.dart';
import '../../data/repositories/service_repository_impl.dart';
import '../../data/repositories/sync_repository_impl.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/repositories/auth_repository_interface.dart';
import '../../domain/repositories/dashboard_repository_interface.dart';
import '../../domain/repositories/mpesa_repository_interface.dart';
import '../../domain/repositories/service_repository_interface.dart';
import '../../domain/repositories/sync_repository_interface.dart';
import '../../domain/repositories/transaction_repository_interface.dart';
import '../network/connectivity_checker.dart';
import '../secure_storage/jwt_storage.dart';

/// Centralized Service Locator / Dependency Injection container
class ServiceLocator {
  ServiceLocator._();

  static final ServiceLocator instance = ServiceLocator._();

  late final AppDatabase db;
  late final TransactionsDao transactionsDao;
  late final SyncQueueDao syncQueueDao;
  late final RevenueServicesDao revenueServicesDao;
  late final JwtStorage jwtStorage;
  late final ApiClient apiClient;
  late final ConnectivityChecker connectivityChecker;

  late final AuthRepositoryInterface authRepository;
  late final ServiceRepositoryInterface serviceRepository;
  late final TransactionRepositoryInterface transactionRepository;
  late final SyncRepositoryInterface syncRepository;
  late final MpesaRepositoryInterface mpesaRepository;
  late final DashboardRepositoryInterface dashboardRepository;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  /// Initialize all application services and repositories
  Future<void> initialize() async {
    if (_initialized) return;

    // 1. Core Services & Storage
    db = AppDatabase();
    transactionsDao = db.transactionsDao;
    syncQueueDao = db.syncQueueDao;
    revenueServicesDao = db.revenueServicesDao;

    jwtStorage = JwtStorage();
    apiClient = ApiClient();
    connectivityChecker = ConnectivityChecker();

    // 2. Read stored county (empty string on first launch, pre-login)
    final countyId = await jwtStorage.getCountyId() ?? '';

    // 3. Repositories
    authRepository = AuthRepositoryImpl(
      apiClient: apiClient,
      jwtStorage: jwtStorage,
      countyId: countyId,
    );

    serviceRepository = ServiceRepositoryImpl(
      revenueServicesDao: revenueServicesDao,
      apiClient: apiClient,
      connectivityChecker: connectivityChecker,
      countyId: countyId,
    );

    transactionRepository = TransactionRepositoryImpl(
      transactionsDao: transactionsDao,
      syncQueueDao: syncQueueDao,
      apiClient: apiClient,
      connectivityChecker: connectivityChecker,
      authRepository: authRepository,
      countyId: countyId,
    );

    syncRepository = SyncRepositoryImpl(
      syncQueueDao: syncQueueDao,
      transactionsDao: transactionsDao,
      apiClient: apiClient,
      connectivityChecker: connectivityChecker,
      countyId: countyId,
    );

    mpesaRepository = MpesaRepositoryImpl(apiClient: apiClient);

    dashboardRepository = DashboardRepositoryImpl(
      transactionsDao: transactionsDao,
      syncQueueDao: syncQueueDao,
      apiClient: apiClient,
      connectivityChecker: connectivityChecker,
      countyId: countyId,
    );

    _initialized = true;
  }

  /// Reset/dispose services (e.g. for user logout or tests)
  Future<void> dispose() async {
    if (!_initialized) return;
    await db.closeDb();
    _initialized = false;
  }
}

// Made with Bob
