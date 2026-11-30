import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
  });

  final String message;
  final int? statusCode;

  factory ApiException.fromDioException(DioException exception) {
    final message = switch (exception.type) {
      DioExceptionType.connectionTimeout => 'The connection timed out.',
      DioExceptionType.sendTimeout => 'Sending the request timed out.',
      DioExceptionType.receiveTimeout => 'The server response timed out.',
      DioExceptionType.badResponse => 'The server returned an error response.',
      DioExceptionType.cancel => 'The request was cancelled.',
      DioExceptionType.connectionError => 'Could not connect to the server.',
      _ => 'An unexpected network error occurred.',
    };

    return ApiException(
      message: message,
      statusCode: exception.response?.statusCode,
    );
  }

  @override
  String toString() =>
      statusCode == null ? message : '$message (status $statusCode)';
}
