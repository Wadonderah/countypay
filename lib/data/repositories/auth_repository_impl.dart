import '../../core/secure_storage/jwt_storage.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository_interface.dart';
import '../remote/api_client.dart';
import '../remote/endpoints.dart';

/// Concrete implementation of [AuthRepositoryInterface]
class AuthRepositoryImpl implements AuthRepositoryInterface {
  final ApiClient _apiClient;
  final JwtStorage _jwtStorage;

  AuthRepositoryImpl({
    required ApiClient apiClient,
    required JwtStorage jwtStorage,
  })  : _apiClient = apiClient,
        _jwtStorage = jwtStorage;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      Endpoints.login,
      data: {
        'email': email,
        'password': password,
      },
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

    return authResult;
  }

  @override
  Future<AuthResult> register({
    required String email,
    required String password,
    required String name,
    required String role,
    required String countyId,
    String? wardId,
    String? phoneNumber,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '${Endpoints.auth}/register',
      data: {
        'email': email,
        'password': password,
        'name': name,
        'role': role,
        'countyId': countyId,
        if (wardId != null) 'wardId': wardId,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
      },
    );

    final data = response.data;
    if (data == null) {
      throw Exception('Empty response from registration endpoint');
    }

    final authResult = AuthResult.fromJson(data);
    _apiClient.setAuthToken(authResult.accessToken);
    _apiClient.setCountyId(authResult.user.countyId);
    if (authResult.user.wardId != null) {
      _apiClient.setWardId(authResult.user.wardId!);
    }

    await _jwtStorage.saveAccessToken(authResult.accessToken);
    await _jwtStorage.saveRefreshToken(authResult.refreshToken);

    return authResult;
  }

  @override
  Future<String> refreshToken(String refreshToken) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      Endpoints.refreshToken,
      data: {'refreshToken': refreshToken},
    );

    final data = response.data;
    final newAccessToken = data?['access_token'] as String? ?? data?['accessToken'] as String?;
    if (newAccessToken == null) {
      throw Exception('Failed to obtain new access token');
    }

    _apiClient.setAuthToken(newAccessToken);
    await _jwtStorage.saveAccessToken(newAccessToken);

    return newAccessToken;
  }

  @override
  Future<void> logout() async {
    try {
      await _apiClient.post(Endpoints.logout);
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
      final response = await _apiClient.get<Map<String, dynamic>>(Endpoints.profile);
      final data = response.data;
      if (data == null) return null;

      final userData = data['user'] as Map<String, dynamic>? ?? data;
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

  @override
  Future<bool> isAuthenticated() async {
    final token = await _jwtStorage.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _apiClient.post(
      Endpoints.forgotPassword,
      data: {'email': email},
    );
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await _apiClient.post(
      Endpoints.resetPassword,
      data: {
        'token': token,
        'newPassword': newPassword,
      },
    );
  }

  @override
  Future<User> updateProfile({String? name, String? phoneNumber}) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      Endpoints.profile,
      data: {
        if (name != null) 'name': name,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
      },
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
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }
}

// Made with Bob
