import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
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
      throw ApiException.fromDioException(exception);
    }
  }
}
