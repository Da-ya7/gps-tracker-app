import 'package:dio/dio.dart';

import '../constants/api_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

class ApiClient {
  ApiClient({
    String baseUrl = ApiConfig.baseUrl,
    required TokenStorage tokenStorage,
    Future<void> Function()? onUnauthorized,
  }) : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: ApiConfig.connectionTimeout,
            sendTimeout: ApiConfig.sendTimeout,
            receiveTimeout: ApiConfig.receiveTimeout,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        ) {
    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: tokenStorage,
        apiOrigin: Uri.parse(baseUrl),
        onUnauthorized: onUnauthorized,
      ),
    );
  }

  final Dio dio;
}
