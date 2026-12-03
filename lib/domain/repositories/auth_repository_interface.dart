import '../entities/user.dart';

/// Authentication repository interface
/// Defines contract for authentication operations
abstract class AuthRepositoryInterface {
  /// Login with email and password
  /// Returns User object and JWT token on success
  /// Throws exception on failure
  Future<AuthResult> login({required String email, required String password});

  /// Register a new user
  /// Returns User object and JWT token on success
  /// Throws exception on failure
  Future<AuthResult> register({
    required String email,
    required String password,
    required String name,
    required String role,
    required String countyId,
    String? wardId,
    String? phoneNumber,
  });

  /// Refresh JWT token using refresh token
  /// Returns new access token
  /// Throws exception on failure
  Future<String> refreshToken(String refreshToken);

  /// Logout current user
  /// Clears local tokens and notifies backend
  Future<void> logout();

  /// Get currently authenticated user
  /// Returns null if not authenticated
  Future<User?> getCurrentUser();

  /// Check if user is authenticated
  Future<bool> isAuthenticated();

  /// Request password reset
  Future<void> requestPasswordReset(String email);

  /// Reset password with token
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });

  /// Update user profile
  Future<User> updateProfile({String? name, String? phoneNumber});

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

/// Authentication result containing user and tokens
class AuthResult {
  final User user;
  final String accessToken;
  final String refreshToken;

  const AuthResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': user.toJson(),
      'access_token': accessToken,
      'refresh_token': refreshToken,
    };
  }
}

// Made with Bob
