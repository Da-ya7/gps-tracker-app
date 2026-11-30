import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    required Uri apiOrigin,
    Future<void> Function()? onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _apiOrigin = apiOrigin,
        _onUnauthorized = onUnauthorized;

  static const String _loginPath = '/api/v1/auth/login';
  static const String requiresAuthExtraKey = 'requiresAuth';

  final TokenStorage _tokenStorage;
  final Uri _apiOrigin;
  final Future<void> Function()? _onUnauthorized;
  bool _isHandlingUnauthorized = false;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers.removeWhere(
      (key, value) => key.toLowerCase() == 'authorization',
    );

    if (_isLoginRequest(options) ||
        options.extra[requiresAuthExtraKey] != true ||
        options.uri.origin != _apiOrigin.origin) {
      handler.next(options);
      return;
    }

    try {
      final token = await _tokenStorage.readToken();
      if (token != null && token.trim().isNotEmpty) {
        options.headers['Authorization'] = 'Bearer ${token.trim()}';
      }
      handler.next(options);
    } on TokenStorageException catch (exception) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: exception,
        ),
      );
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 &&
        _requiresAuthentication(err.requestOptions) &&
        !_isHandlingUnauthorized) {
      _isHandlingUnauthorized = true;
      try {
        await _onUnauthorized?.call();
      } finally {
        _isHandlingUnauthorized = false;
      }
    }

    handler.next(err);
  }

  bool _isLoginRequest(RequestOptions options) {
    return options.uri.path == _loginPath;
  }

  bool _requiresAuthentication(RequestOptions options) {
    return !_isLoginRequest(options) &&
        options.extra[requiresAuthExtraKey] == true &&
        options.uri.origin == _apiOrigin.origin;
  }
}
