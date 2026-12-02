import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_tracking_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location_repository.dart';

import '../../helpers/auth_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance
      .handleAppLifecycleStateChanged(AppLifecycleState.resumed);

  group('VehicleLocation', () {
    test('parses coordinates, speed, status, and converts timestamp to UTC',
        () {
      final location = VehicleLocation.fromJson(_locationJson(
        timestamp: '2026-03-01T10:00:00+05:30',
      ));

      expect(location.vehicleId, 'BUS-7');
      expect(location.latitude, 13.0827);
      expect(location.longitude, 80.2707);
      expect(location.speed, 32.5);
      expect(location.status, VehicleLocationStatus.online);
      expect(location.timestamp, DateTime.utc(2026, 3, 1, 4, 30));
      expect(location.hasCoordinates, isTrue);
    });

    test('accepts a no-fix response with nullable GPS fields', () {
      final location = VehicleLocation.fromJson({
        'vehicle_id': 'BUS-7',
        'latitude': null,
        'longitude': null,
        'speed': null,
        'timestamp': null,
        'status': 'offline',
      });

      expect(location.hasCoordinates, isFalse);
      expect(location.timestamp, isNull);
      expect(location.speed, isNull);
    });

    test('rejects invalid or incomplete coordinates and timestamps', () {
      for (final json in [
        _locationJson(latitude: 91),
        _locationJson(longitude: 181),
        _locationJson(longitude: null),
        _locationJson(timestamp: '2026-03-01T10:00:00'),
      ]) {
        expect(
          () => VehicleLocation.fromJson(json),
          throwsA(isA<ApiException>()),
        );
      }
    });

    test('parses full route_progress object defensively', () {
      final location = VehicleLocation.fromJson({
        ..._locationJson(),
        'route_progress': {
          'percent': 62.4,
          'distance_total_km': 14.82,
          'distance_travelled_km': 9.25,
          'distance_remaining_km': 5.57,
          'avg_speed_kmh': 28.4,
          'eta_seconds': 706,
          'eta_at': '2026-12-02T06:44:10Z',
          'off_route': false,
          'distance_from_route_m': 18.2,
          'arrived': false,
        },
      });

      final progress = location.routeProgress;
      expect(progress, isNotNull);
      expect(progress!.percent, 62.4);
      expect(progress.distanceTotalKm, 14.82);
      expect(progress.distanceTravelledKm, 9.25);
      expect(progress.distanceRemainingKm, 5.57);
      expect(progress.avgSpeedKmh, 28.4);
      expect(progress.etaSeconds, 706);
      expect(progress.etaAt, DateTime.utc(2026, 12, 2, 6, 44, 10));
      expect(progress.offRoute, isFalse);
      expect(progress.distanceFromRouteM, 18.2);
      expect(progress.arrived, isFalse);
    });

    test('parses partial route_progress object with ints and missing keys', () {
      final location = VehicleLocation.fromJson({
        ..._locationJson(),
        'route_progress': {
          'percent': 50,
          'distance_remaining_km': 3,
          'arrived': true,
        },
      });

      final progress = location.routeProgress;
      expect(progress, isNotNull);
      expect(progress!.percent, 50.0);
      expect(progress.distanceRemainingKm, 3.0);
      expect(progress.arrived, isTrue);
      expect(progress.distanceTotalKm, isNull);
      expect(progress.distanceTravelledKm, isNull);
      expect(progress.avgSpeedKmh, isNull);
      expect(progress.etaSeconds, isNull);
      expect(progress.etaAt, isNull);
      expect(progress.offRoute, isNull);
      expect(progress.distanceFromRouteM, isNull);
    });

    test('handles null, absent, and non-map route_progress without throwing',
        () {
      final absent = VehicleLocation.fromJson(_locationJson());
      final explicitNull = VehicleLocation.fromJson({
        ..._locationJson(),
        'route_progress': null,
      });
      final wrongContainer = VehicleLocation.fromJson({
        ..._locationJson(),
        'route_progress': 'unexpected-string',
      });

      expect(absent.routeProgress, isNull);
      expect(explicitNull.routeProgress, isNull);
      expect(wrongContainer.routeProgress, isNull);
      expect(RouteProgress.fromJson(null), const RouteProgress());
      expect(RouteProgress.fromJson('not-a-map'), const RouteProgress());
    });

    test('ignores wrong types (strings/NaN) in route_progress without throwing',
        () {
      final location = VehicleLocation.fromJson({
        ..._locationJson(),
        'route_progress': {
          'percent': '62.4',
          'distance_total_km': '14.82',
          'distance_travelled_km': true,
          'distance_remaining_km': double.nan,
          'avg_speed_kmh': '28.4',
          'eta_seconds': '706',
          'eta_at': 'not-a-valid-date',
          'off_route': 'false',
          'distance_from_route_m': '18.2',
          'arrived': 'true',
        },
      });

      final progress = location.routeProgress;
      expect(progress, isNotNull);
      expect(progress!.percent, isNull);
      expect(progress.distanceTotalKm, isNull);
      expect(progress.distanceTravelledKm, isNull);
      expect(progress.distanceRemainingKm, isNull);
      expect(progress.avgSpeedKmh, isNull);
      expect(progress.etaSeconds, isNull);
      expect(progress.etaAt, isNull);
      expect(progress.offRoute, isNull);
      expect(progress.distanceFromRouteM, isNull);
      expect(progress.arrived, isNull);
    });
  });

  test('requests the authenticated current-user location endpoint', () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (options) {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/me/vehicle/location');
        expect(options.headers['Authorization'], 'Bearer stored-jwt');
        expect(options.queryParameters, isEmpty);
        return _jsonResponse(_locationJson());
      },
    );
    addTearDown(harness.dispose);

    final location = await harness.container
        .read(vehicleLocationRepositoryProvider)
        .getCurrentLocation();

    expect(location.vehicleId, 'BUS-7');
    expect(location.hasCoordinates, isTrue);
  });

  test('reports an unassigned vehicle separately from missing GPS data',
      () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (_) => _jsonResponse(
        {'detail': 'No assignment found for the current user'},
        statusCode: 404,
      ),
    );
    addTearDown(harness.dispose);

    await expectLater(
      harness.container
          .read(vehicleLocationRepositoryProvider)
          .getCurrentLocation(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'No vehicle is currently assigned to your account.',
        ),
      ),
    );
  });

  test('unauthorized location response uses the existing auth flow', () async {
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
          .read(vehicleLocationRepositoryProvider)
          .getCurrentLocation(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.invalidSession,
        ),
      ),
    );

    expect(storage.token, isNull);
    expect(storage.deleteCount, 1);
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
  });

  test('polling refreshes data and preserves the last location on error',
      () async {
    var requestCount = 0;
    final repository = _FakeVehicleLocationRepository(() async {
      requestCount++;
      if (requestCount == 1) return VehicleLocation.fromJson(_locationJson());
      throw const ApiException(
        kind: ApiFailureKind.connection,
        message: 'Network unavailable.',
      );
    });
    final container = _trackingContainer(
      repository,
      interval: const Duration(hours: 1),
    );
    addTearDown(container.dispose);

    container.read(vehicleTrackingProvider);
    await _flushMicrotasks();
    final firstLocation = container.read(vehicleTrackingProvider).location;
    expect(firstLocation, isNotNull);

    container.read(vehicleTrackingProvider.notifier).retry();
    await _flushMicrotasks();

    final state = container.read(vehicleTrackingProvider);
    expect(requestCount, 2);
    expect(state.location, same(firstLocation));
    expect(state.errorMessage, 'Network unavailable.');
  });

  test('periodic polling applies newer coordinates', () async {
    var requestCount = 0;
    final container = _trackingContainer(
      _FakeVehicleLocationRepository(() async {
        requestCount++;
        return VehicleLocation.fromJson(
          _locationJson(latitude: 13.0827 + requestCount / 1000),
        );
      }),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(container.dispose);

    container.read(vehicleTrackingProvider);
    await Future<void>.delayed(const Duration(milliseconds: 35));

    final state = container.read(vehicleTrackingProvider);
    expect(requestCount, greaterThan(1));
    expect(state.location!.latitude, greaterThan(13.0837));
  });

  test('polling prevents overlapping requests and stops when tracking stops',
      () async {
    final pendingRequest = Completer<VehicleLocation>();
    var requestCount = 0;
    final container = _trackingContainer(
      _FakeVehicleLocationRepository(() {
        requestCount++;
        return pendingRequest.future;
      }),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(container.dispose);

    container.read(vehicleTrackingProvider);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(requestCount, 1);

    container.read(vehicleTrackingProvider.notifier).stopTracking();
    pendingRequest.complete(VehicleLocation.fromJson(_locationJson()));
    await _flushMicrotasks();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(requestCount, 1);
    expect(container.read(vehicleTrackingProvider).isTracking, isFalse);
    expect(container.read(vehicleTrackingProvider).location, isNull);
  });

  test('polling pauses in background and resumes in foreground', () async {
    var requestCount = 0;
    final container = _trackingContainer(
      _FakeVehicleLocationRepository(() async {
        requestCount++;
        return VehicleLocation.fromJson(_locationJson());
      }),
      interval: const Duration(milliseconds: 10),
    );
    addTearDown(container.dispose);

    container.read(vehicleTrackingProvider);
    await _flushMicrotasks();
    expect(requestCount, 1);

    WidgetsBinding.instance
        .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(requestCount, 1);

    WidgetsBinding.instance
        .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(requestCount, greaterThan(1));
  });

  test('logout stops polling and provider disposal cancels its timer',
      () async {
    var requestCount = 0;
    final container = _trackingContainer(
      _FakeVehicleLocationRepository(() async {
        requestCount++;
        return VehicleLocation.fromJson(_locationJson());
      }),
      interval: const Duration(milliseconds: 10),
    );
    container.read(vehicleTrackingProvider);
    await _flushMicrotasks();
    expect(requestCount, 1);

    (container.read(authControllerProvider.notifier)
            as _AuthenticatedAuthController)
        .expireSession();
    await _flushMicrotasks();
    expect(container.read(vehicleTrackingProvider).isTracking, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(requestCount, 1);
    container.dispose();

    final disposedContainer = _trackingContainer(
      _FakeVehicleLocationRepository(() async {
        requestCount++;
        return VehicleLocation.fromJson(_locationJson());
      }),
      interval: const Duration(milliseconds: 10),
    );
    disposedContainer.read(vehicleTrackingProvider);
    await _flushMicrotasks();
    expect(requestCount, 2);
    disposedContainer.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(requestCount, 2);
  });
}

Map<String, Object?> _locationJson({
  Object? latitude = 13.0827,
  Object? longitude = 80.2707,
  String? timestamp = '2026-03-01T10:00:00Z',
}) {
  return {
    'vehicle_id': 'BUS-7',
    'latitude': latitude,
    'longitude': longitude,
    'speed': 32.5,
    'timestamp': timestamp,
    'status': 'online',
  };
}

ResponseBody _jsonResponse(
  Map<String, Object?> body, {
  int statusCode = 200,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    },
  );
}

Future<void> _flushMicrotasks() => Future<void>.delayed(Duration.zero);

ProviderContainer _trackingContainer(
  VehicleLocationRepository repository, {
  required Duration interval,
}) {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(_AuthenticatedAuthController.new),
      vehicleLocationRepositoryProvider.overrideWithValue(repository),
      vehicleLocationPollingIntervalProvider.overrideWithValue(interval),
    ],
  );
  container.listen(vehicleTrackingProvider, (_, __) {});
  return container;
}

class _AuthenticatedAuthController extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.authenticated);

  void expireSession() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

class _FakeVehicleLocationRepository implements VehicleLocationRepository {
  const _FakeVehicleLocationRepository(this._fetch);

  final Future<VehicleLocation> Function() _fetch;

  @override
  Future<VehicleLocation> getCurrentLocation() => _fetch();
}
