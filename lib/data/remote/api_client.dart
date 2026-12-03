import 'package:dio/dio.dart';
import '../../config/environment.dart';
import 'endpoints.dart' as api;
import 'refresh_token_interceptor.dart';

/// API client for making HTTP requests
/// Uses Dio with interceptors for token management and error handling
class ApiClient {
  late final Dio _dio;

  /// Singleton instance
  static final ApiClient _instance = ApiClient._internal();

  factory ApiClient() => _instance;

  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: Environment.apiBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          api.Headers.contentType: api.ContentTypes.json,
          api.Headers.accept: api.ContentTypes.json,
          api.Headers.appVersion: Environment.appVersion,
        },
        // Let Dio route every non-2xx response through onError. In particular,
        // 401 must reach RefreshTokenInterceptor before ApiClient maps it.
        validateStatus: (status) =>
            status != null && status >= 200 && status < 300,
      ),
    );

    // Add interceptors
    _dio.interceptors.add(RefreshTokenInterceptor(_dio));

    // Add logging interceptor in debug mode
    if (Environment.isDevelopment) {
      _dio.interceptors.add(
        LogInterceptor(
          // Payment payloads and profile responses contain personal data.
          requestBody: false,
          responseBody: false,
          error: true,
          requestHeader: false,
          responseHeader: false,
        ),
      );
    }
  }

  /// Get Dio instance for custom usage
  Dio get dio => _dio;

  /// Set authorization token
  void setAuthToken(String token) {
    _dio.options.headers[api.Headers.authorization] = 'Bearer $token';
  }

  /// Clear authorization token
  void clearAuthToken() {
    _dio.options.headers.remove(api.Headers.authorization);
  }

  /// Set county ID header
  void setCountyId(String countyId) {
    _dio.options.headers[api.Headers.countyId] = countyId;
  }

  /// Set ward ID header
  void setWardId(String wardId) {
    _dio.options.headers[api.Headers.wardId] = wardId;
  }

  /// GET request
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST request
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// PUT request
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// PATCH request
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// DELETE request
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Download file
  Future<Response> download(
    String urlPath,
    dynamic savePath, {
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool deleteOnError = true,
    String lengthHeader = Headers.contentLengthHeader,
    Options? options,
  }) async {
    try {
      return await _dio.download(
        urlPath,
        savePath,
        onReceiveProgress: onReceiveProgress,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        deleteOnError: deleteOnError,
        lengthHeader: lengthHeader,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Handle Dio errors
  Exception _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkException(
          'Connection timeout. Please check your internet connection.',
        );

      case DioExceptionType.badResponse:
        return _handleHttpError(error.response);

      case DioExceptionType.cancel:
        return ApiException('Request cancelled');

      case DioExceptionType.connectionError:
        return NetworkException(
          'No internet connection. Please check your network settings.',
        );

      case DioExceptionType.badCertificate:
        return NetworkException('SSL certificate error');

      case DioExceptionType.unknown:
      default:
        return NetworkException(
          'An unexpected error occurred: ${error.message}',
        );
    }
  }

  /// Handle HTTP error responses
  Exception _handleHttpError(Response? response) {
    if (response == null) {
      return ApiException('Unknown error occurred');
    }

    final statusCode = response.statusCode ?? 0;
    final data = response.data;

    String message = 'An error occurred';
    if (data is Map<String, dynamic> && data.containsKey('message')) {
      message = data['message'] as String;
    } else if (data is String) {
      message = data;
    }

    switch (statusCode) {
      case api.StatusCodes.badRequest:
        return ValidationException(message, data);

      case api.StatusCodes.unauthorized:
        return UnauthorizedException(message);

      case api.StatusCodes.forbidden:
        return ForbiddenException(message);

      case api.StatusCodes.notFound:
        return NotFoundException(message);

      case api.StatusCodes.conflict:
        return ConflictException(message);

      case api.StatusCodes.unprocessableEntity:
        return ValidationException(message, data);

      case api.StatusCodes.tooManyRequests:
        return RateLimitException(message);

      default:
        return ApiException(message, statusCode: statusCode, data: data);
    }
  }
}

/// Base API exception
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  ApiException(this.message, {this.statusCode, this.data});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

/// Network exception
class NetworkException implements Exception {
  final String message;

  NetworkException(this.message);

  @override
  String toString() => 'NetworkException: $message';
}

/// Unauthorized exception (401)
class UnauthorizedException implements Exception {
  final String message;

  UnauthorizedException(this.message);

  @override
  String toString() => 'UnauthorizedException: $message';
}

/// Forbidden exception (403)
class ForbiddenException implements Exception {
  final String message;

  ForbiddenException(this.message);

  @override
  String toString() => 'ForbiddenException: $message';
}

/// Not found exception (404)
class NotFoundException implements Exception {
  final String message;

  NotFoundException(this.message);

  @override
  String toString() => 'NotFoundException: $message';
}

/// Conflict exception (409)
class ConflictException implements Exception {
  final String message;

  ConflictException(this.message);

  @override
  String toString() => 'ConflictException: $message';
}

/// Validation exception (400, 422)
class ValidationException implements Exception {
  final String message;
  final dynamic errors;

  ValidationException(this.message, this.errors);

  @override
  String toString() => 'ValidationException: $message';
}

/// Rate limit exception (429)
class RateLimitException implements Exception {
  final String message;

  RateLimitException(this.message);

  @override
  String toString() => 'RateLimitException: $message';
}

// Made with Bob
