import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/storage/token_storage.dart';
import 'gps_history_record.dart';

abstract interface class VehicleHistoryRepository {
  Future<GpsHistoryPage> getHistory({
    required DateTime from,
    required DateTime to,
    required int limit,
    required int offset,
  });
}

class ApiVehicleHistoryRepository implements VehicleHistoryRepository {
  const ApiVehicleHistoryRepository(this._dio);

  static const String _noAssignmentDetail =
      'No assignment found for the current user';

  final Dio _dio;

  @override
  Future<GpsHistoryPage> getHistory({
    required DateTime from,
    required DateTime to,
    required int limit,
    required int offset,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/v1/me/vehicle/history',
        queryParameters: {
          'from': from.toUtc().toIso8601String(),
          'to': to.toUtc().toIso8601String(),
          'limit': limit,
          'offset': offset,
        },
        options: Options(
          extra: {
            AuthInterceptor.requiresAuthExtraKey: true,
          },
        ),
      );
      final page = GpsHistoryPage.fromJson(response.data);
      if (page.limit != limit || page.offset != offset) {
        throw ApiException.unexpectedResponse();
      }
      return page;
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
      if (exception.response?.statusCode == 422) {
        throw const ApiException(
          kind: ApiFailureKind.validation,
          message: 'The server rejected the selected history time range.',
          statusCode: 422,
        );
      }
      if (_isUnassignedResponse(exception)) {
        throw const ApiException(
          kind: ApiFailureKind.unexpected,
          message: 'No vehicle is currently assigned to your account.',
          statusCode: 404,
        );
      }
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
