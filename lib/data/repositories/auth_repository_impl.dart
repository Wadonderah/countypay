import '../../core/secure_storage/jwt_storage.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository_interface.dart';
import '../remote/api_client.dart';
import '../remote/endpoints.dart';
import 'county_scoped_repository.dart';

/// Concrete implementation of [AuthRepositoryInterface]
class AuthRepositoryImpl extends CountyScopedRepository
    implements AuthRepositoryInterface {
  final ApiClient _apiClient;
  final JwtStorage _jwtStorage;

  AuthRepositoryImpl({
    required ApiClient apiClient,
    required JwtStorage jwtStorage,
    required String countyId,
  }) : _apiClient = apiClient,
       _jwtStorage = jwtStorage,
       super(countyId: countyId);

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      Endpoints.login,
      data: {'email': email, 'password': password},
    );

    final data = response.data;
    if (data == null) {
      throw Exception('Empty response from login endpoint');
    }

    final authResult = AuthResult.fromJson(data);
    _apiClient.setAuthToken(authResult.accessToken);
    _apiClient.setCountyId(authResult.user.countyId);
    if (authResult.user.wardId != null) {
      _apiClient.setWardId(authResult.user.wardId!);
    }

    await _jwtStorage.saveAccessToken(authResult.accessToken);
    await _jwtStorage.saveRefreshToken(authResult.refreshToken);
    await _jwtStorage.saveCountyId(authResult.user.countyId);

    return authResult;
  }

  @override
  Future<String> refreshToken(String refreshToken) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      Endpoints.refreshToken,
      data: {'refreshToken': refreshToken},
    );

    final tokens = _tokensFrom(response.data);
    final accessToken =
        tokens?['accessToken'] as String? ?? tokens?['access_token'] as String?;
    final rotatedRefreshToken =
        tokens?['refreshToken'] as String? ??
        tokens?['refresh_token'] as String?;
    if (accessToken == null) {
      throw Exception('Failed to obtain new access token');
    }

    _apiClient.setAuthToken(accessToken);
    await _jwtStorage.saveAccessToken(accessToken);
    if (rotatedRefreshToken != null) {
      await _jwtStorage.saveRefreshToken(rotatedRefreshToken);
    }

    return accessToken;
  }

  @override
  Future<void> logout() async {
    try {
      var refreshToken = await _jwtStorage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        // Rotate first so an expired access token cannot cause the interceptor
        // to retry logout with a refresh token the server has already revoked.
        final refreshResponse = await _apiClient.post<Map<String, dynamic>>(
          Endpoints.refreshToken,
          data: {'refreshToken': refreshToken},
        );
        final tokens = _tokensFrom(refreshResponse.data);
        final accessToken =
            tokens?['accessToken'] as String? ??
            tokens?['access_token'] as String?;
        final rotatedRefreshToken =
            tokens?['refreshToken'] as String? ??
            tokens?['refresh_token'] as String?;
        if (accessToken != null) {
          _apiClient.setAuthToken(accessToken);
          await _jwtStorage.saveAccessToken(accessToken);
        }
        if (rotatedRefreshToken != null) {
          refreshToken = rotatedRefreshToken;
          await _jwtStorage.saveRefreshToken(rotatedRefreshToken);
        }
        await _apiClient.post(
          Endpoints.logout,
          data: {'refreshToken': refreshToken},
        );
      }
    } catch (_) {
      // Ignore network errors during logout
    } finally {
      _apiClient.clearAuthToken();
      await _jwtStorage.clearTokens();
    }
  }

  @override
  Future<User?> getCurrentUser() async {
    try {
      final token = await _jwtStorage.getAccessToken();
      if (token == null || token.isEmpty) return null;

      _apiClient.setAuthToken(token);
      final response = await _apiClient.get<Map<String, dynamic>>(
        Endpoints.profile,
      );
      final data = response.data;
      if (data == null) return null;

      final payload = data['data'] is Map<String, dynamic>
          ? data['data'] as Map<String, dynamic>
          : data;
      final userData = payload['user'] as Map<String, dynamic>? ?? payload;
      final user = User.fromJson(userData);

      _apiClient.setCountyId(user.countyId);
      if (user.wardId != null) {
        _apiClient.setWardId(user.wardId!);
      }
      return user;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _tokensFrom(Map<String, dynamic>? envelope) {
    final payload = envelope?['data'] is Map<String, dynamic>
        ? envelope!['data'] as Map<String, dynamic>
        : envelope;
    if (payload?['tokens'] is Map<String, dynamic>) {
      return payload!['tokens'] as Map<String, dynamic>;
    }
    return payload;
  }

  @override
  Future<bool> isAuthenticated() async {
    final token = await _jwtStorage.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _apiClient.post(Endpoints.forgotPassword, data: {'email': email});
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await _apiClient.post(
      Endpoints.resetPassword,
      data: {'token': token, 'newPassword': newPassword},
    );
  }

  @override
  Future<User> updateProfile({String? name, String? phoneNumber}) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      Endpoints.profile,
      data: {'name': ?name, 'phoneNumber': ?phoneNumber},
    );

    final data = response.data;
    if (data == null) {
      throw Exception('Failed to update user profile');
    }

    final userData = data['user'] as Map<String, dynamic>? ?? data;
    return User.fromJson(userData);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _apiClient.post(
      Endpoints.changePassword,
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }
}

// Made with Bob
