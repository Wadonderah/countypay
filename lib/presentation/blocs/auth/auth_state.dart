import 'package:equatable/equatable.dart';
import '../../../domain/entities/user.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final User user;
  final String token;

  const AuthAuthenticated({required this.user, required this.token});

  /// Human-readable county name for the authenticated user.
  String get countyName => user.kenyanCounty.displayName;

  /// Human-readable role name for the authenticated user.
  String get roleName => user.userRole.displayName;

  @override
  List<Object?> get props => [user, token];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

class AuthTokenRefreshing extends AuthState {
  final User user;

  const AuthTokenRefreshing(this.user);

  @override
  List<Object?> get props => [user];
}

// Made with Bob
