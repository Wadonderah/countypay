import 'package:equatable/equatable.dart';

/// Signup-specific state hierarchy, intentionally separate from [AuthState].
///
/// Signup errors must not overwrite the main auth state (e.g. a logged-in user
/// previewing the signup screen). By keeping this hierarchy disconnected from
/// [AuthState], the [SignupCubit] and the [AuthCubit] can coexist independently.
abstract class AuthSignupState extends Equatable {
  const AuthSignupState();

  @override
  List<Object?> get props => [];
}

/// Default state before any signup attempt.
class AuthSignupInitial extends AuthSignupState {
  const AuthSignupInitial();
}

/// Signup request is in-flight.
class AuthSignupLoading extends AuthSignupState {
  const AuthSignupLoading();
}

/// Signup completed successfully.
class AuthSignupSuccess extends AuthSignupState {
  const AuthSignupSuccess();
}

/// Signup failed with [message] describing the error.
class AuthSignupError extends AuthSignupState {
  final String message;

  const AuthSignupError(this.message);

  @override
  List<Object?> get props => [message];
}
