import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/route_summary.dart';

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

  group('listRoutes', () {
    test('fetches routes and parses RouteSummary defensively', () async {
      final harness = AuthTestHarness(
        storage: MemoryTokenStorage(token: 'stored-jwt'),
        responseHandler: (options) {
          expect(options.method, 'GET');
          expect(options.path, '/api/v1/routes');
          expect(options.headers['Authorization'], 'Bearer stored-jwt');
          return ResponseBody.fromString(
            jsonEncode([
              {
                'id': 1,
                'name': 'OMR Express',
                'description': 'Morning corridor',
                'start_name': 'Pallikaranai',
                'end_name': 'Tharamani',
                'point_count': 6,
                'vehicle_count': 2,
              },
              {
                'id': 2,
                'name': null,
                'description': '   ',
                'point_count': 4.0,
              },
            ]),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        },
      );
      addTearDown(harness.dispose);

      final routes =
          await harness.container.read(routeRepositoryProvider).listRoutes();

      expect(routes, hasLength(2));
      expect(routes[0].id, 1);
      expect(routes[0].name, 'OMR Express');
      expect(routes[0].description, 'Morning corridor');
      expect(routes[0].startName, 'Pallikaranai');
      expect(routes[0].endName, 'Tharamani');
      expect(routes[0].pointCount, 6);
      expect(routes[0].vehicleCount, 2);

      expect(routes[1], const RouteSummary(
        id: 2,
        name: 'Route 2',
        description: null,
        startName: '',
        endName: '',
        pointCount: 4,
        vehicleCount: 0,
      ));
    });

    test('maps 429 rate limit on listRoutes', () async {
      final harness = AuthTestHarness(
        storage: MemoryTokenStorage(token: 'stored-jwt'),
        responseHandler: (_) => _jsonResponse(
          {'detail': 'Too many requests'},
          statusCode: 429,
        ),
      );
      addTearDown(harness.dispose);

      await expectLater(
        harness.container.read(routeRepositoryProvider).listRoutes(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiFailureKind.rateLimited)
              .having(
                (e) => e.message,
                'message',
                'Too many attempts, try again in a minute',
              ),
        ),
      );
    });
  });

  group('selectRoute', () {
    test('posts route_id and parses assigned route and vehicle', () async {
      late RequestOptions request;
      final harness = AuthTestHarness(
        storage: MemoryTokenStorage(token: 'stored-jwt'),
        responseHandler: (options) {
          request = options;
          return _jsonResponse(
            {
              'route': _routeJson(),
              'vehicle': {'id': 7, 'code': 'BUS-7', 'plate': 'TN-01-AB-1234'},
            },
            statusCode: 201,
          );
        },
      );
      addTearDown(harness.dispose);

      final result =
          await harness.container.read(routeRepositoryProvider).selectRoute(12);

      expect(request.method, 'POST');
      expect(request.path, '/api/v1/me/assignment');
      final body = request.data is String
          ? jsonDecode(request.data as String)
          : request.data;
      expect(body, {'route_id': 12});
      expect(result.route?.id, 12);
      expect(result.vehicle?.code, 'BUS-7');
    });

    test('maps 409 already selected, 409 no vehicle, 404, 422, and 429',
        () async {
      final cases = [
        (
          statusCode: 409,
          body: {'detail': 'User already has an active assignment'},
          kind: ApiFailureKind.conflict,
          message: 'Route already selected',
        ),
        (
          statusCode: 409,
          body: {'detail': 'No vehicle assigned to this route'},
          kind: ApiFailureKind.conflict,
          message: 'No vehicle available for this route yet',
        ),
        (
          statusCode: 404,
          body: {'detail': 'Route not found'},
          kind: ApiFailureKind.unexpected,
          message: 'The selected route could not be found.',
        ),
        (
          statusCode: 422,
          body: {'detail': 'Invalid route_id'},
          kind: ApiFailureKind.validation,
          message: 'Could not select this route. Please try another route.',
        ),
        (
          statusCode: 429,
          body: {'detail': 'Rate limit exceeded'},
          kind: ApiFailureKind.rateLimited,
          message: 'Too many attempts, try again in a minute',
        ),
      ];

      for (final testCase in cases) {
        final harness = AuthTestHarness(
          storage: MemoryTokenStorage(token: 'stored-jwt'),
          responseHandler: (_) => _jsonResponse(
            testCase.body,
            statusCode: testCase.statusCode,
          ),
        );

        await expectLater(
          harness.container.read(routeRepositoryProvider).selectRoute(12),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kind, 'kind', testCase.kind)
                .having((e) => e.message, 'message', testCase.message)
                .having((e) => e.statusCode, 'statusCode', testCase.statusCode),
          ),
        );
        harness.dispose();
      }
    });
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
