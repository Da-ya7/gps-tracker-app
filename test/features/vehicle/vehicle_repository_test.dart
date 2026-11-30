import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/vehicle/data/vehicle_repository.dart';

import '../../helpers/auth_test_harness.dart';
import '../../helpers/mock_http_client_adapter.dart';

void main() {
  test('requests the assigned vehicle with the stored bearer token',
      () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (options) {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/me/vehicle');
        expect(options.headers['Authorization'], 'Bearer stored-jwt');
        return _jsonResponse({'id': 7, 'code': 'BUS-7', 'plate': 'ABC-123'});
      },
    );
    addTearDown(harness.dispose);

    final vehicle = await harness.container
        .read(vehicleRepositoryProvider)
        .getAssignedVehicle();

    expect(vehicle?.id, 7);
    expect(vehicle?.code, 'BUS-7');
    expect(vehicle?.plate, 'ABC-123');
  });

  test('maps the backend no-assignment 404 to an empty result', () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (_) => _jsonResponse(
        {'detail': 'No assignment found for the current user'},
        statusCode: 404,
      ),
    );
    addTearDown(harness.dispose);

    final vehicle = await harness.container
        .read(vehicleRepositoryProvider)
        .getAssignedVehicle();

    expect(vehicle, isNull);
  });

  test('does not treat unrelated 404 responses as no assignment', () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (_) => _jsonResponse(
        {'detail': 'Resource not found'},
        statusCode: 404,
      ),
    );
    addTearDown(harness.dispose);

    await expectLater(
      harness.container
          .read(vehicleRepositoryProvider)
          .getAssignedVehicle(),
      throwsA(isA<ApiException>()),
    );
  });

  test('rejects a malformed vehicle response', () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (_) => _jsonResponse({'code': 'BUS-7'}),
    );
    addTearDown(harness.dispose);

    await expectLater(
      harness.container
          .read(vehicleRepositoryProvider)
          .getAssignedVehicle(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.unexpectedResponse,
        ),
      ),
    );
  });

  test('unauthorized vehicle response uses the existing auth flow',
      () async {
    final storage = MemoryTokenStorage(token: 'stored-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (options) {
        if (options.path == '/api/v1/auth/me') {
          return _jsonResponse({
            'id': 42,
            'email': 'driver@example.com',
            'name': 'Test Driver',
            'is_active': true,
            'created_at': '2026-01-02T03:04:05Z',
          });
        }
        return _jsonResponse(
          {'detail': 'Could not validate credentials'},
          statusCode: 401,
        );
      },
    );
    addTearDown(harness.dispose);

    final authController =
        harness.container.read(authControllerProvider.notifier);
    await authController.restoreSession();

    await expectLater(
      harness.container
          .read(vehicleRepositoryProvider)
          .getAssignedVehicle(),
      throwsA(isA<ApiException>()),
    );

    expect(storage.token, isNull);
    expect(storage.deleteCount, 1);
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
  });
}

ResponseBody _jsonResponse(
  Map<String, Object?> body, {
  int statusCode = 200,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}
