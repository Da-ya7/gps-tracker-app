import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/storage/token_storage.dart';
import 'assigned_route.dart';
import 'route_summary.dart';

abstract interface class RouteRepository {
  Future<AssignedRoute?> getAssignedRoute();

  Future<List<RouteSummary>> listRoutes();

  Future<RouteSelectionResult> selectRoute(int routeId);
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

  @override
  Future<List<RouteSummary>> listRoutes() async {
    try {
      final response = await _dio.get<Object?>(
        '/api/v1/routes',
        options: Options(
          extra: {
            AuthInterceptor.requiresAuthExtraKey: true,
          },
        ),
      );
      final raw = response.data;
      final List<Object?> items;
      if (raw is List<Object?>) {
        items = raw;
      } else if (raw is Map && raw['items'] is List<Object?>) {
        items = raw['items'] as List<Object?>;
      } else {
        throw ApiException.unexpectedResponse();
      }
      return items.map(RouteSummary.fromJson).toList(growable: false);
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
      if (exception.response?.statusCode == 429) {
        throw const ApiException(
          kind: ApiFailureKind.rateLimited,
          message: 'Too many attempts, try again in a minute',
          statusCode: 429,
        );
      }
      throw ApiException.fromDioException(exception);
    }
  }

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/v1/me/assignment',
        data: {'route_id': routeId},
        options: Options(
          extra: {
            AuthInterceptor.requiresAuthExtraKey: true,
          },
        ),
      );
      return RouteSelectionResult.fromJson(response.data);
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
      final statusCode = exception.response?.statusCode;
      if (statusCode == 404) {
        throw const ApiException(
          kind: ApiFailureKind.unexpected,
          message: 'The selected route could not be found.',
          statusCode: 404,
        );
      }
      if (statusCode == 409) {
        final detail = _extractDetail(exception.response?.data);
        final isNoVehicle = detail != null &&
            (detail.contains('vehicle') || detail.contains('bus'));
        throw ApiException(
          kind: ApiFailureKind.conflict,
          message: isNoVehicle
              ? 'No vehicle available for this route yet'
              : 'Route already selected',
          statusCode: 409,
        );
      }
      if (statusCode == 422) {
        throw const ApiException(
          kind: ApiFailureKind.validation,
          message: 'Could not select this route. Please try another route.',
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

  String? _extractDetail(Object? data) {
    if (data is Map && data['detail'] is String) {
      return (data['detail'] as String).toLowerCase();
    }
    return null;
  }

  bool _isUnassignedResponse(DioException exception) {
    final response = exception.response;
    final data = response?.data;
    return response?.statusCode == 404 &&
        data is Map<String, dynamic> &&
        data['detail'] == _noAssignmentDetail;
  }
}
