import 'package:dio/dio.dart';
import 'endpoints.dart' as api;
import '../../core/secure_storage/jwt_storage.dart';

/// Interceptor to automatically refresh JWT tokens
/// Intercepts 401 responses and attempts to refresh the access token
class RefreshTokenInterceptor extends Interceptor {
  final Dio _dio;
  final JwtStorage _jwtStorage = JwtStorage();

  bool _isRefreshing = false;
  final List<RequestOptions> _requestsQueue = [];

  RefreshTokenInterceptor(this._dio);

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Check if error is 401 Unauthorized
    if (err.response?.statusCode == api.StatusCodes.unauthorized) {
      final requestOptions = err.requestOptions;

      // Don't retry if it's already a refresh token request
      if (requestOptions.path.contains(api.Endpoints.refreshToken)) {
        // Refresh token failed, clear tokens and logout
        await _jwtStorage.clearTokens();
        return handler.reject(err);
      }

      // If already refreshing, queue the request
      if (_isRefreshing) {
        _requestsQueue.add(requestOptions);
        return;
      }

      _isRefreshing = true;

      try {
        // Attempt to refresh the token
        final newAccessToken = await _refreshToken();

        if (newAccessToken != null) {
          // Update the authorization header
          requestOptions.headers[api.Headers.authorization] =
              'Bearer $newAccessToken';

          // Retry the original request
          final response = await _dio.fetch(requestOptions);

          // Process queued requests
          await _processQueue(newAccessToken);

          return handler.resolve(response);
        } else {
          // Refresh failed, clear tokens
          await _jwtStorage.clearTokens();
          await _rejectQueue(err);
          return handler.reject(err);
        }
      } catch (e) {
        // Refresh failed, clear tokens
        await _jwtStorage.clearTokens();
        await _rejectQueue(err);
        return handler.reject(err);
      } finally {
        _isRefreshing = false;
      }
    }

    return handler.next(err);
  }

  /// Refresh the access token using the refresh token
  Future<String?> _refreshToken() async {
    try {
      final refreshToken = await _jwtStorage.getRefreshToken();

      if (refreshToken == null) {
        return null;
      }

      final response = await _dio.post(
        api.Endpoints.refreshToken,
        data: {'refresh_token': refreshToken},
        options: Options(
          headers: {api.Headers.authorization: 'Bearer $refreshToken'},
        ),
      );

      if (response.statusCode == api.StatusCodes.ok) {
        final data = response.data as Map<String, dynamic>;
        final newAccessToken = data['access_token'] as String;
        final newRefreshToken = data['refresh_token'] as String?;

        // Save new tokens
        await _jwtStorage.saveAccessToken(newAccessToken);
        if (newRefreshToken != null) {
          await _jwtStorage.saveRefreshToken(newRefreshToken);
        }

        return newAccessToken;
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Process queued requests with new token
  Future<void> _processQueue(String newAccessToken) async {
    for (final requestOptions in _requestsQueue) {
      try {
        requestOptions.headers[api.Headers.authorization] =
            'Bearer $newAccessToken';
        await _dio.fetch(requestOptions);
      } catch (e) {
        // Ignore errors for queued requests
      }
    }
    _requestsQueue.clear();
  }

  /// Reject all queued requests
  Future<void> _rejectQueue(DioException error) async {
    _requestsQueue.clear();
  }
}

// Made with Bob
