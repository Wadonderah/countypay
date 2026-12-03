import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_cubit.dart';
import '../blocs/auth/auth_state.dart';

/// Widget that shows/hides content based on user role
class RoleGuard extends StatelessWidget {
  final List<String> allowedRoles;
  final Widget child;
  final Widget? fallback;

  const RoleGuard({
    Key? key,
    required this.allowedRoles,
    required this.child,
    this.fallback,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          final userRole = state.user.role;
          if (allowedRoles.contains(userRole)) {
            return child;
          }
        }
        return fallback ?? const SizedBox.shrink();
      },
    );
  }

  /// Show content only for officers
  factory RoleGuard.officer({required Widget child, Widget? fallback}) {
    return RoleGuard(
      allowedRoles: const ['officer'],
      child: child,
      fallback: fallback,
    );
  }

  /// Show content only for supervisors
  factory RoleGuard.supervisor({required Widget child, Widget? fallback}) {
    return RoleGuard(
      allowedRoles: const ['supervisor'],
      child: child,
      fallback: fallback,
    );
  }

  /// Show content only for CFOs
  factory RoleGuard.cfo({required Widget child, Widget? fallback}) {
    return RoleGuard(
      allowedRoles: const ['cfo'],
      child: child,
      fallback: fallback,
    );
  }

  /// Show content for supervisors and CFOs
  factory RoleGuard.supervisorAndAbove({
    required Widget child,
    Widget? fallback,
  }) {
    return RoleGuard(
      allowedRoles: const ['supervisor', 'cfo'],
      child: child,
      fallback: fallback,
    );
  }

  /// Show content for all authenticated users
  factory RoleGuard.authenticated({required Widget child, Widget? fallback}) {
    return RoleGuard(
      allowedRoles: const ['officer', 'supervisor', 'cfo'],
      child: child,
      fallback: fallback,
    );
  }
}

/// Function to check if user has a specific role
bool hasRole(BuildContext context, String role) {
  final authState = context.read<AuthCubit>().state;
  if (authState is AuthAuthenticated) {
    return authState.user.role == role;
  }
  return false;
}

/// Function to check if user has any of the specified roles
bool hasAnyRole(BuildContext context, List<String> roles) {
  final authState = context.read<AuthCubit>().state;
  if (authState is AuthAuthenticated) {
    return roles.contains(authState.user.role);
  }
  return false;
}

/// Function to get current user role
String? getCurrentUserRole(BuildContext context) {
  final authState = context.read<AuthCubit>().state;
  if (authState is AuthAuthenticated) {
    return authState.user.role;
  }
  return null;
}

/// Extension on BuildContext for easier role checking
extension RoleCheckExtension on BuildContext {
  bool get isOfficer => hasRole(this, 'officer');
  bool get isSupervisor => hasRole(this, 'supervisor');
  bool get isCFO => hasRole(this, 'cfo');
  bool get isSupervisorOrAbove => hasAnyRole(this, ['supervisor', 'cfo']);
  String? get userRole => getCurrentUserRole(this);
}

// Made with Bob
