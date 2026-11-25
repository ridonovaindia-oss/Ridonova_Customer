import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/api_endpoints.dart';

/// Interceptor that attaches the Bearer Auth Token to outgoing HTTP requests
/// and automatically refreshes tokens on 401 Unauthorized before falling back to logout.
class AuthInterceptor extends Interceptor {
  final FlutterSecureStorage _secureStorage;
  static const String tokenKey = 'auth_token';
  static const String _isNewUserKey = 'is_new_user';

  bool _isRefreshing = false;
  final List<Completer<String?>> _refreshQueue = [];

  AuthInterceptor({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _secureStorage.read(key: tokenKey);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;

    // Do not attempt refresh on auth endpoints (login, verify-otp, refresh-token itself)
    if (statusCode == 401 && !path.contains('/api/auth/')) {
      final oldToken = await _secureStorage.read(key: tokenKey);
      if (oldToken == null || oldToken.isEmpty) {
        return handler.next(err);
      }

      if (_isRefreshing) {
        // Queue pending requests while refresh is in flight
        final completer = Completer<String?>();
        _refreshQueue.add(completer);
        final newToken = await completer.future;

        if (newToken != null && newToken.isNotEmpty) {
          try {
            final response = await _retryRequest(err.requestOptions, newToken);
            return handler.resolve(response);
          } catch (retryErr) {
            return handler.next(err);
          }
        }
        return handler.next(err);
      }

      _isRefreshing = true;

      try {
        final refreshDio = Dio(
          BaseOptions(
            baseUrl: ApiEndpoints.baseUrl,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $oldToken',
            },
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
          ),
        );

        final res = await refreshDio.post(ApiEndpoints.refreshToken);

        if ((res.statusCode == 200 || res.statusCode == 201) && res.data != null) {
          String? newToken;
          if (res.data is Map) {
            final dataMap = res.data as Map;
            if (dataMap['data'] is Map && dataMap['data']['token'] != null) {
              newToken = dataMap['data']['token']?.toString();
            } else if (dataMap['token'] != null) {
              newToken = dataMap['token']?.toString();
            } else if (dataMap['result'] is Map && dataMap['result']['token'] != null) {
              newToken = dataMap['result']['token']?.toString();
            }
          }

          if (newToken != null && newToken.isNotEmpty) {
            await _secureStorage.write(key: tokenKey, value: newToken);

            // Unblock queued requests
            for (final completer in _refreshQueue) {
              if (!completer.isCompleted) {
                completer.complete(newToken);
              }
            }
            _refreshQueue.clear();
            _isRefreshing = false;

            // Retry original failed request with new token
            final response = await _retryRequest(err.requestOptions, newToken);
            return handler.resolve(response);
          }
        }

        // Failed to get a valid new token (e.g. 7 days grace expired)
        await _clearSession();
        for (final completer in _refreshQueue) {
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        }
        _refreshQueue.clear();
      } catch (refreshErr) {
        // Token could not be renewed (e.g., expired > 7 days) -> clear saved token
        await _clearSession();
        for (final completer in _refreshQueue) {
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        }
        _refreshQueue.clear();
      } finally {
        _isRefreshing = false;
      }
    }

    return handler.next(err);
  }

  Future<void> _clearSession() async {
    await _secureStorage.delete(key: tokenKey);
    await _secureStorage.delete(key: _isNewUserKey);
  }

  Future<Response<dynamic>> _retryRequest(RequestOptions requestOptions, String newToken) async {
    final options = Options(
      method: requestOptions.method,
      headers: Map<String, dynamic>.from(requestOptions.headers)
        ..['Authorization'] = 'Bearer $newToken',
      responseType: requestOptions.responseType,
      contentType: requestOptions.contentType,
      validateStatus: requestOptions.validateStatus,
      receiveTimeout: requestOptions.receiveTimeout,
      sendTimeout: requestOptions.sendTimeout,
      extra: requestOptions.extra,
    );

    final dio = Dio(
      BaseOptions(
        baseUrl: requestOptions.baseUrl.isNotEmpty ? requestOptions.baseUrl : ApiEndpoints.baseUrl,
      ),
    );

    return dio.request(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      cancelToken: requestOptions.cancelToken,
      options: options,
      onReceiveProgress: requestOptions.onReceiveProgress,
      onSendProgress: requestOptions.onSendProgress,
    );
  }
}
