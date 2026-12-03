import 'package:dio/dio.dart';

import '../../core/secure_storage/jwt_storage.dart';
import 'endpoints.dart' as api;

/// Refreshes an expired access token once and retries concurrent requests.
class RefreshTokenInterceptor extends Interceptor {
  RefreshTokenInterceptor(this._dio);

  static const _retryKey = 'countyPayAuthRetry';

  final Dio _dio;
  final JwtStorage _jwtStorage = JwtStorage();
  Future<String?>? _refreshInFlight;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != api.StatusCodes.unauthorized) {
      handler.next(err);
      return;
    }

    final request = err.requestOptions;
    final isRefreshRequest = request.path.contains(api.Endpoints.refreshToken);
    if (isRefreshRequest || request.extra[_retryKey] == true) {
      await _clearSessionCredentials();
      handler.reject(err);
      return;
    }

    _refreshInFlight ??= _refreshToken();
    final accessToken = await _refreshInFlight;
    if (accessToken == null) {
      await _clearSessionCredentials();
      handler.reject(err);
      return;
    }

    try {
      request.headers[api.Headers.authorization] = 'Bearer $accessToken';
      request.extra[_retryKey] = true;
      final response = await _dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.reject(retryError);
    }
  }

  Future<String?> _refreshToken() async {
    try {
      final refreshToken = await _jwtStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return null;

      final response = await _dio.post<Map<String, dynamic>>(
        api.Endpoints.refreshToken,
        data: {'refreshToken': refreshToken},
        options: Options(
          headers: {api.Headers.authorization: 'Bearer $refreshToken'},
          extra: const {_retryKey: true},
        ),
      );

      final envelope = response.data;
      final data = envelope?['data'] is Map<String, dynamic>
          ? envelope!['data'] as Map<String, dynamic>
          : envelope;
      final tokens = data?['tokens'] is Map<String, dynamic>
          ? data!['tokens'] as Map<String, dynamic>
          : data;
      final accessToken =
          tokens?['accessToken'] as String? ??
          tokens?['access_token'] as String?;
      final nextRefreshToken =
          tokens?['refreshToken'] as String? ??
          tokens?['refresh_token'] as String?;
      if (accessToken == null || accessToken.isEmpty) return null;

      await _jwtStorage.saveAccessToken(accessToken);
      if (nextRefreshToken != null && nextRefreshToken.isNotEmpty) {
        await _jwtStorage.saveRefreshToken(nextRefreshToken);
      }
      _dio.options.headers[api.Headers.authorization] = 'Bearer $accessToken';
      return accessToken;
    } catch (_) {
      return null;
    } finally {
      _refreshInFlight = null;
    }
  }

  Future<void> _clearSessionCredentials() async {
    _dio.options.headers.remove(api.Headers.authorization);
    await _jwtStorage.clearTokens();
  }
}
