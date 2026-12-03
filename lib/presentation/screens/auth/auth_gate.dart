import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/routes.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';
import '../workspace/county_pay_workspace.dart';
import 'login_screen.dart';

/// Selects the app entry screen from the validated, server-provided user role.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          final role = state.user.role.toLowerCase();
          final route = _homeRouteForRole(role);
          if (route != null) {
            return CountyPayWorkspace(initialRoute: route, roleName: role);
          }
          return _UnsupportedRoleScreen(role: state.user.role);
        }

        if (state is AuthInitial || state is AuthTokenRefreshing) {
          return const _LoadingScreen();
        }
        return const LoginScreen();
      },
    );
  }

  static String? homeRouteForRole(String role) => _homeRouteForRole(role);

  static String? _homeRouteForRole(String role) => switch (role) {
    'officer' => AppRoutes.officerDashboard,
    'supervisor' => AppRoutes.supervisorDashboard,
    'cfo' => AppRoutes.cfoDashboard,
    'admin' => AppRoutes.cfoDashboard,
    _ => null,
  };
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      ),
    ),
  );
}

class _UnsupportedRoleScreen extends StatelessWidget {
  const _UnsupportedRoleScreen({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.admin_panel_settings_outlined, size: 48),
              const SizedBox(height: 18),
              Text(
                'Workspace access is not configured for "$role".',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => context.read<AuthCubit>().logout(),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
