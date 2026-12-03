import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure storage for JWT tokens
/// Uses flutter_secure_storage for encrypted storage
class JwtStorage {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _countyIdKey = 'county_id';
  static const String _wardIdKey = 'ward_id';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  /// Save access token
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  /// Get access token
  Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  /// Save refresh token
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  /// Get refresh token
  Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  /// Save user ID
  Future<void> saveUserId(String userId) async {
    await _storage.write(key: _userIdKey, value: userId);
  }

  /// Get user ID
  Future<String?> getUserId() async {
    return await _storage.read(key: _userIdKey);
  }

  /// Save county ID
  Future<void> saveCountyId(String countyId) async {
    await _storage.write(key: _countyIdKey, value: countyId);
  }

  /// Get county ID
  Future<String?> getCountyId() async {
    return await _storage.read(key: _countyIdKey);
  }

  /// Save ward ID
  Future<void> saveWardId(String wardId) async {
    await _storage.write(key: _wardIdKey, value: wardId);
  }

  /// Get ward ID
  Future<String?> getWardId() async {
    return await _storage.read(key: _wardIdKey);
  }

  /// Clear all tokens
  Future<void> clearTokens() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _userIdKey);
    await _storage.delete(key: _countyIdKey);
    await _storage.delete(key: _wardIdKey);
  }

  /// Clear all storage
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final accessToken = await getAccessToken();
    return accessToken != null && accessToken.isNotEmpty;
  }

  /// Save all auth data at once
  Future<void> saveAuthData({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String countyId,
    String? wardId,
  }) async {
    await Future.wait([
      saveAccessToken(accessToken),
      saveRefreshToken(refreshToken),
      saveUserId(userId),
      saveCountyId(countyId),
      if (wardId != null) saveWardId(wardId),
    ]);
  }

  /// Get all auth data at once
  Future<Map<String, String?>> getAuthData() async {
    final results = await Future.wait([
      getAccessToken(),
      getRefreshToken(),
      getUserId(),
      getCountyId(),
      getWardId(),
    ]);

    return {
      'access_token': results[0],
      'refresh_token': results[1],
      'user_id': results[2],
      'county_id': results[3],
      'ward_id': results[4],
    };
  }
}

// Made with Bob
