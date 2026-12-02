import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/storage/token_storage.dart';
import 'current_user.dart';
import 'login_response.dart';

class AuthRepository {
  const AuthRepository(this._dio);

  final Dio _dio;

  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/v1/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      return LoginResponse.fromJson(response.data);
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
      throw ApiException.fromDioException(exception);
    }
  }

  Future<LoginResponse> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/v1/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
        },
      );

      return LoginResponse.fromJson(response.data);
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
      final statusCode = exception.response?.statusCode;
      if (statusCode == 409) {
        throw const ApiException(
          kind: ApiFailureKind.conflict,
          message: 'This email is already registered',
          statusCode: 409,
        );
      }
      if (statusCode == 422) {
        throw const ApiException(
          kind: ApiFailureKind.validation,
          message: 'Please check your name, email, and password and try again.',
          statusCode: 422,
        );
      }
      if (statusCode == 429) {
        throw const ApiException(
          kind: ApiFailureKind.rateLimited,
          message: 'Too many attempts, try again in a minute',
          statusCode: 429,
        );
      }
      throw ApiException.fromDioException(exception);
    }
  }

  Future<CurrentUser> getCurrentUser() async {
    try {
      final response = await _dio.get<Object?>(
        '/api/v1/auth/me',
        options: Options(
          extra: {
            AuthInterceptor.requiresAuthExtraKey: true,
          },
        ),
      );
      return CurrentUser.fromJson(response.data);
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
      throw ApiException.fromDioException(exception);
    }
  }
}
