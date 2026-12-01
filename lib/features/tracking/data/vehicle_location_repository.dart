import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/storage/token_storage.dart';
import 'vehicle_location.dart';

abstract interface class VehicleLocationRepository {
  Future<VehicleLocation> getCurrentLocation();
}

class ApiVehicleLocationRepository implements VehicleLocationRepository {
  const ApiVehicleLocationRepository(this._dio);

  static const String _noAssignmentDetail =
      'No assignment found for the current user';

  final Dio _dio;

  @override
  Future<VehicleLocation> getCurrentLocation() async {
    try {
      final response = await _dio.get<Object?>(
        '/api/v1/me/vehicle/location',
        options: Options(
          extra: {
            AuthInterceptor.requiresAuthExtraKey: true,
          },
        ),
      );
      return VehicleLocation.fromJson(response.data);
    } on DioException catch (exception) {
      final error = exception.error;
      if (error is TokenStorageException) throw error;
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
