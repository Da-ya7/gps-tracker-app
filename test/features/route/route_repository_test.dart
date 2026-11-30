import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';

import '../../helpers/auth_test_harness.dart';

void main() {
  test('requests the assigned route with the saved Bearer token', () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (options) {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/me/route');
        expect(options.headers['Authorization'], 'Bearer stored-jwt');
        return _jsonResponse(_routeJson());
      },
    );
    addTearDown(harness.dispose);

    final route = await harness.container
        .read(routeRepositoryProvider)
        .getAssignedRoute();

    expect(route?.name, 'North Loop');
    expect(route?.points.map((point) => point.seq), [1, 2]);
  });

  test('maps the backend unassigned 404 to an empty result', () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (_) => _jsonResponse(
        {'detail': 'No assignment found for the current user'},
        statusCode: 404,
      ),
    );
    addTearDown(harness.dispose);

    final route = await harness.container
        .read(routeRepositoryProvider)
        .getAssignedRoute();

    expect(route, isNull);
  });

  test('does not convert another 404 response to an empty route', () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (_) => _jsonResponse(
        {'detail': 'Different not-found condition'},
        statusCode: 404,
      ),
    );
    addTearDown(harness.dispose);

    await expectLater(
      harness.container
          .read(routeRepositoryProvider)
          .getAssignedRoute(),
      throwsA(isA<ApiException>()),
    );
  });

  test('a 401 clears the session through the existing auth controller',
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

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();
    await expectLater(
      harness.container
          .read(routeRepositoryProvider)
          .getAssignedRoute(),
      throwsA(isA<ApiException>()),
    );

    expect(storage.token, isNull);
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
  });
}

Map<String, Object?> _routeJson() => {
      'id': 12,
      'name': 'North Loop',
      'description': 'The route description',
      'start_name': 'Depot',
      'end_name': 'Terminal',
      'points': [
        {'seq': 1, 'lat': 13.0827, 'lng': 80.2707},
        {'seq': 2, 'lat': 13.09, 'lng': 80.28},
      ],
    };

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
