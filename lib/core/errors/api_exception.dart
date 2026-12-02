import 'package:dio/dio.dart';

enum ApiFailureKind {
  invalidCredentials,
  invalidSession,
  inactiveAccount,
  validation,
  conflict,
  rateLimited,
  server,
  connection,
  timeout,
  unexpectedResponse,
  unexpected,
}

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  final ApiFailureKind kind;
  final String message;
  final int? statusCode;

  factory ApiException.fromDioException(DioException exception) {
    final statusCode = exception.response?.statusCode;

    if (statusCode == 401) {
      final isLoginRequest =
          exception.requestOptions.uri.path.endsWith('/api/v1/auth/login');
      return ApiException(
        kind: isLoginRequest
            ? ApiFailureKind.invalidCredentials
            : ApiFailureKind.invalidSession,
        message: isLoginRequest
            ? 'The email or password is incorrect.'
            : 'Your session is no longer valid. Please sign in again.',
        statusCode: 401,
      );
    }
    if (statusCode == 403) {
      return const ApiException(
        kind: ApiFailureKind.inactiveAccount,
        message: 'This account is inactive. Please contact your administrator.',
        statusCode: 403,
      );
    }
    if (statusCode == 422) {
      return const ApiException(
        kind: ApiFailureKind.validation,
        message: 'The server could not accept those login details.',
        statusCode: 422,
      );
    }
    if (statusCode != null && statusCode >= 500) {
      return ApiException(
        kind: ApiFailureKind.server,
        message: 'The server encountered a problem. Please try again later.',
        statusCode: statusCode,
      );
    }

    if (exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.sendTimeout ||
        exception.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        kind: ApiFailureKind.timeout,
        message: 'The server took too long to respond. Please try again.',
      );
    }
    if (exception.type == DioExceptionType.connectionError) {
      return const ApiException(
        kind: ApiFailureKind.connection,
        message: 'Cannot reach the server. Check your internet connection and '
            'confirm the API is running.',
      );
    }
    if (exception.error is FormatException) {
      return const ApiException(
        kind: ApiFailureKind.unexpectedResponse,
        message: 'The server returned an unexpected response. Please try again.',
      );
    }

    return const ApiException(
      kind: ApiFailureKind.unexpected,
      message: 'Something went wrong. Please try again.',
    );
  }

  factory ApiException.unexpectedResponse() {
    return const ApiException(
      kind: ApiFailureKind.unexpectedResponse,
      message: 'The server returned an unexpected response. Please try again.',
    );
  }

  @override
  String toString() => message;
}
