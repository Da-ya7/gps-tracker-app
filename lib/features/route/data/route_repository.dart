import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/storage/token_storage.dart';
import 'assigned_route.dart';

abstract interface class RouteRepository {
  Future<AssignedRoute?> getAssignedRoute();
}

class ApiRouteRepository implements RouteRepository {
  const ApiRouteRepository(this._dio);

  static const String _noAssignmentDetail =
      'No assignment found for the current user';

  final Dio _dio;

  @override
  Future<AssignedRoute?> getAssignedRoute() async {
    try {
      final response = await _dio.get<Object?>(
        '/api/v1/me/route',
        options: Options(
          extra: {
            AuthInterceptor.requiresAuthExtraKey: true,
          },
        ),
      );
      return AssignedRoute.fromJson(response.data);
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
      if (_isUnassignedResponse(exception)) return null;
      throw ApiException.fromDioException(exception);
    }
  }

  bool _isUnassignedResponse(DioException exception) {
    final response = exception.response;
    final data = response?.data;
    return response?.statusCode == 404 &&
        data is Map<String, dynamic> &&
        data['detail'] == _noAssignmentDetail;
  }
}
