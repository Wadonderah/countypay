import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/auth_repository_interface.dart';
import '../../../core/secure_storage/jwt_storage.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepositoryInterface _authRepository;
  final JwtStorage _jwtStorage;

  AuthCubit({
    required AuthRepositoryInterface authRepository,
    required JwtStorage jwtStorage,
  }) : _authRepository = authRepository,
       _jwtStorage = jwtStorage,
       super(const AuthInitial());

  /// Check if user is already authenticated on app start
  Future<void> checkAuthStatus() async {
    try {
      final token = await _jwtStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        // Validate token and get user info
        final user = await _authRepository.getCurrentUser();
        if (user != null) {
          emit(AuthAuthenticated(user: user, token: token));
        } else {
          await logout();
        }
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (e) {
      emit(const AuthUnauthenticated());
    }
  }

  /// Login with email and password
  Future<void> login({required String email, required String password}) async {
    try {
      emit(const AuthLoading());

      final result = await _authRepository.login(
        email: email,
        password: password,
      );

      // Store tokens
      await _jwtStorage.saveAccessToken(result.accessToken);
      await _jwtStorage.saveRefreshToken(result.refreshToken);

      emit(AuthAuthenticated(user: result.user, token: result.accessToken));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  /// Register new user
  Future<void> register({
    required String email,
    required String password,
    required String name,
    required String role,
    required String countyId,
    String? wardId,
    String? phoneNumber,
  }) async {
    try {
      emit(const AuthLoading());

      final result = await _authRepository.register(
        email: email,
        password: password,
        name: name,
        role: role,
        countyId: countyId,
        wardId: wardId,
        phoneNumber: phoneNumber,
      );

      // Store tokens
      await _jwtStorage.saveAccessToken(result.accessToken);
      await _jwtStorage.saveRefreshToken(result.refreshToken);

      emit(AuthAuthenticated(user: result.user, token: result.accessToken));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  /// Refresh access token
  Future<void> refreshToken() async {
    try {
      final currentState = state;
      if (currentState is AuthAuthenticated) {
        emit(AuthTokenRefreshing(currentState.user));

        final refreshToken = await _jwtStorage.getRefreshToken();
        if (refreshToken == null) {
          await logout();
          return;
        }

        final newToken = await _authRepository.refreshToken(refreshToken);
        await _jwtStorage.saveAccessToken(newToken);

        emit(AuthAuthenticated(user: currentState.user, token: newToken));
      }
    } catch (e) {
      await logout();
    }
  }

  /// Logout user
  Future<void> logout() async {
    try {
      await _authRepository.logout();
      await _jwtStorage.clearTokens();
      emit(const AuthUnauthenticated());
    } catch (e) {
      // Even if logout fails on server, clear local tokens
      await _jwtStorage.clearTokens();
      emit(const AuthUnauthenticated());
    }
  }

  /// Request password reset
  Future<void> requestPasswordReset(String email) async {
    try {
      emit(const AuthLoading());
      await _authRepository.requestPasswordReset(email);
      emit(const AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  /// Reset password with token
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      emit(const AuthLoading());
      await _authRepository.resetPassword(
        token: token,
        newPassword: newPassword,
      );
      emit(const AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  /// Update user profile
  Future<void> updateProfile({String? name, String? phoneNumber}) async {
    try {
      final currentState = state;
      if (currentState is! AuthAuthenticated) return;

      final updatedUser = await _authRepository.updateProfile(
        name: name,
        phoneNumber: phoneNumber,
      );

      emit(AuthAuthenticated(user: updatedUser, token: currentState.token));
    } catch (e) {
      final currentState = state;
      emit(AuthError(e.toString()));
      if (currentState is AuthAuthenticated) {
        emit(currentState);
      }
    }
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final currentState = state;
      if (currentState is! AuthAuthenticated) return;

      await _authRepository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

      // Password changed successfully, keep user logged in
      // No state change needed
    } catch (e) {
      emit(AuthError(e.toString()));
      if (state is AuthAuthenticated) {
        // Restore authenticated state after showing error
      }
    }
  }
}

// Made with Bob
