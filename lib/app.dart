import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/environment.dart';
import 'config/routes.dart';
import 'config/themes.dart';
import 'core/di/service_locator.dart';
import 'domain/repositories/auth_repository_interface.dart';
import 'domain/repositories/dashboard_repository_interface.dart';
import 'domain/repositories/mpesa_repository_interface.dart';
import 'domain/repositories/service_repository_interface.dart';
import 'domain/repositories/sync_repository_interface.dart';
import 'domain/repositories/transaction_repository_interface.dart';
import 'presentation/blocs/auth/auth_cubit.dart';
import 'presentation/blocs/dashboard/dashboard_cubit.dart';
import 'presentation/blocs/mpesa/mpesa_cubit.dart';
import 'presentation/blocs/service/service_cubit.dart';
import 'presentation/blocs/sync/sync_cubit.dart';
import 'presentation/blocs/transaction/transaction_cubit.dart';
import 'presentation/blocs/auth/auth_state.dart';
import 'presentation/screens/auth/auth_gate.dart';
import 'presentation/screens/auth/forgot_password_screen.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/workspace/county_pay_workspace.dart';

/// Root application widget
class CountyPayApp extends StatelessWidget {
  const CountyPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final locator = ServiceLocator.instance;

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepositoryInterface>.value(
          value: locator.authRepository,
        ),
        RepositoryProvider<ServiceRepositoryInterface>.value(
          value: locator.serviceRepository,
        ),
        RepositoryProvider<TransactionRepositoryInterface>.value(
          value: locator.transactionRepository,
        ),
        RepositoryProvider<SyncRepositoryInterface>.value(
          value: locator.syncRepository,
        ),
        RepositoryProvider<MpesaRepositoryInterface>.value(
          value: locator.mpesaRepository,
        ),
        RepositoryProvider<DashboardRepositoryInterface>.value(
          value: locator.dashboardRepository,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(
            create: (context) => AuthCubit(
              authRepository: locator.authRepository,
              jwtStorage: locator.jwtStorage,
            )..checkAuthStatus(),
          ),
          BlocProvider<SyncCubit>(
            create: (context) =>
                SyncCubit(syncRepository: locator.syncRepository)..initialize(),
          ),
          BlocProvider<TransactionCubit>(
            create: (context) => TransactionCubit(
              transactionRepository: locator.transactionRepository,
            ),
          ),
          BlocProvider<ServiceCubit>(
            create: (context) =>
                ServiceCubit(serviceRepository: locator.serviceRepository),
          ),
          BlocProvider<MpesaCubit>(
            create: (context) =>
                MpesaCubit(mpesaRepository: locator.mpesaRepository),
          ),
          BlocProvider<DashboardCubit>(
            create: (context) => DashboardCubit(
              dashboardRepository: locator.dashboardRepository,
            ),
          ),
        ],
        child: MaterialApp(
          title: Environment.appName,
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.system,
          home: const AuthGate(),
          onGenerateRoute: _onGenerateRoute,
          onUnknownRoute: (settings) {
            return MaterialPageRoute(
              builder: (context) => const _NotFoundScreen(),
            );
          },
        ),
      ),
    );
  }

  /// Generate routes based on route settings
  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    if (settings.name == AppRoutes.login) {
      return MaterialPageRoute(
        builder: (context) => const LoginScreen(),
        settings: settings,
      );
    }

    if (settings.name == AppRoutes.forgotPassword) {
      return MaterialPageRoute(
        builder: (context) => const ForgotPasswordScreen(),
        settings: settings,
      );
    }

    const workspaceRoutes = <String>{
      AppRoutes.officerDashboard,
      AppRoutes.newPayment,
      AppRoutes.paymentMethod,
      AppRoutes.transactionHistory,
      AppRoutes.receiptPreview,
      AppRoutes.qrScanner,
      AppRoutes.supervisorDashboard,
      AppRoutes.wardPerformance,
      AppRoutes.disputes,
      AppRoutes.cfoDashboard,
      AppRoutes.reports,
      AppRoutes.analytics,
      AppRoutes.manageServices,
      AppRoutes.manageOfficers,
      AppRoutes.profile,
      AppRoutes.settings,
      AppRoutes.about,
    };

    final routeName = settings.name;
    if (routeName == null || !workspaceRoutes.contains(routeName)) return null;

    return MaterialPageRoute(
      builder: (context) => _GuardedWorkspaceRoute(route: routeName),
      settings: settings,
    );
  }
}

class _GuardedWorkspaceRoute extends StatelessWidget {
  const _GuardedWorkspaceRoute({required this.route});

  final String route;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) return const LoginScreen();

        final role = state.user.role.toLowerCase();
        final homeRoute = AuthGate.homeRouteForRole(role);
        if (homeRoute == null) return const AuthGate();

        return CountyPayWorkspace(
          initialRoute: _canAccess(role, route) ? route : homeRoute,
          roleName: role,
        );
      },
    );
  }

  bool _canAccess(String role, String route) {
    const shared = {AppRoutes.profile, AppRoutes.settings, AppRoutes.about};
    if (shared.contains(route)) return true;
    final roleRoutes = switch (role) {
      'officer' => {
        AppRoutes.officerDashboard,
        AppRoutes.newPayment,
        AppRoutes.paymentMethod,
        AppRoutes.transactionHistory,
        AppRoutes.receiptPreview,
        AppRoutes.qrScanner,
      },
      'supervisor' => {
        AppRoutes.supervisorDashboard,
        AppRoutes.wardPerformance,
        AppRoutes.disputes,
        AppRoutes.transactionHistory,
        AppRoutes.reports,
      },
      'cfo' || 'admin' => {
        AppRoutes.cfoDashboard,
        AppRoutes.transactionHistory,
        AppRoutes.analytics,
        AppRoutes.reports,
        AppRoutes.manageServices,
        AppRoutes.manageOfficers,
      },
      _ => <String>{},
    };
    return roleRoutes.contains(route);
  }
}

/// 404 Not Found screen
class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: AppSpacing.lg),
            Text('404', style: AppTextStyles.h1),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Page Not Found',
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushReplacementNamed(AppRoutes.initial);
              },
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    );
  }
}

// Made with Bob
