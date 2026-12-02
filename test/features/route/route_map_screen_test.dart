import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/app/widgets/trackline_shell.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/core/map/single_world_crs.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
import 'package:gps_tracker_app/features/route/data/route_summary.dart';
import 'package:gps_tracker_app/features/route/presentation/route_map_screen.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_tracking_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance
      .handleAppLifecycleStateChanged(AppLifecycleState.resumed);

  testWidgets('shows a loading state while the route request is pending',
      (tester) async {
    final request = Completer<AssignedRoute?>();
    await _pumpMapScreen(
      tester,
      repository: _FakeRouteRepository(() => request.future),
    );

    expect(find.bySemanticsLabel('Loading route map'), findsOneWidget);
    request.complete(null);
  });

  testWidgets('shows no-assignment and invalid-coordinate states',
      (tester) async {
    await _pumpMapScreen(
      tester,
      repository: _FakeRouteRepository(() async => null),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No route is currently assigned to your account.'),
      findsOneWidget,
    );

    await _pumpMapScreen(
      tester,
      repository: _FakeRouteRepository(() async => _routeWithInvalidPoints()),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('This route has no valid coordinates to display.'),
      findsOneWidget,
    );
    expect(find.byType(FlutterMap), findsNothing);
  });

  testWidgets('shows a retry action when route loading fails', (tester) async {
    var requestCount = 0;
    await _pumpMapScreen(
      tester,
      repository: _FakeRouteRepository(() async {
        requestCount++;
        if (requestCount == 1) {
          throw const ApiException(
            kind: ApiFailureKind.connection,
            message: 'Cannot reach the server.',
          );
        }
        return _routeWithValidPoints();
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cannot reach the server.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(requestCount, 2);
    expect(find.byType(FlutterMap), findsOneWidget);
  });

  testWidgets('renders ordered route layers and visible map attribution',
      (tester) async {
    await _pumpMapScreen(
      tester,
      repository: _FakeRouteRepository(() async => _routeWithValidPoints()),
      tileProvider: _TestTileProvider(),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byType(PolylineLayer), findsOneWidget);
    expect(find.byType(MarkerLayer), findsOneWidget);
    expect(find.text('OpenStreetMap contributors'), findsOneWidget);

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.crs, isA<SingleWorldEpsg3857>());
    expect(map.options.crs.replicatesWorldLongitude, isFalse);
    final polylineLayer =
        tester.widget<PolylineLayer>(find.byType(PolylineLayer));
    expect(polylineLayer.drawInSingleWorld, isTrue);

    final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(
      tileLayer.urlTemplate,
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    );
  });

  testWidgets('renders the current vehicle marker and allows recentering',
      (tester) async {
    await _pumpMapScreen(
      tester,
      repository: _FakeRouteRepository(() async => _routeWithValidPoints()),
      tileProvider: _TestTileProvider(),
      locationRepository: _FakeVehicleLocationRepository(
        () async => const VehicleLocation(
          vehicleId: 'BUS-7',
          latitude: 13.0827,
          longitude: 80.2707,
          speed: 32.5,
          timestamp: null,
          status: VehicleLocationStatus.online,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vehicle status: online'), findsOneWidget);
    expect(find.text('Speed: 32.5 km/h'), findsOneWidget);
    expect(find.byTooltip('Recenter on vehicle'), findsOneWidget);
    final markerLayers = tester.widgetList<MarkerLayer>(
      find.byType(MarkerLayer),
    );
    expect(
      markerLayers.expand((layer) => layer.markers).where(
            (marker) =>
                marker.key == const ValueKey('current-vehicle-location'),
          ),
      hasLength(1),
    );

    await tester.tap(find.byTooltip('Recenter on vehicle'));
    await tester.pump();
  });

  testWidgets('moves the vehicle marker when location coordinates change',
      (tester) async {
    var requestCount = 0;
    final container = await _pumpMapScreen(
      tester,
      repository: _FakeRouteRepository(() async => _routeWithValidPoints()),
      tileProvider: _TestTileProvider(),
      pollingInterval: const Duration(hours: 1),
      locationRepository: _FakeVehicleLocationRepository(() async {
        requestCount++;
        return VehicleLocation(
          vehicleId: 'BUS-7',
          latitude: requestCount == 1 ? 13.0827 : 13.09,
          longitude: 80.2707,
          speed: null,
          timestamp: DateTime.utc(2026, 3, 1),
          status: VehicleLocationStatus.online,
        );
      }),
    );
    await tester.pumpAndSettle();
    expect(_vehicleMarkerPoint(tester).latitude, 13.0827);

    container.read(vehicleTrackingProvider.notifier).retry();
    await tester.pump();

    expect(requestCount, 2);
    expect(_vehicleMarkerPoint(tester).latitude, 13.09);

    await tester.drag(find.byType(FlutterMap), const Offset(80, 40));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact phone viewport with shell and progress does not overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_AuthenticatedAuthController.new),
        routeRepositoryProvider.overrideWithValue(
          _FakeRouteRepository(() async => _routeWithValidPoints()),
        ),
        vehicleLocationRepositoryProvider.overrideWithValue(
          _FakeVehicleLocationRepository(
            () async => VehicleLocation(
              vehicleId: 'BUS-7',
              latitude: 13.0827,
              longitude: 80.2707,
              speed: 22.4,
              timestamp: DateTime.utc(2026, 12, 2, 10, 17),
              status: VehicleLocationStatus.online,
              routeProgress: RouteProgress(
                percent: 23,
                distanceRemainingKm: 4.5,
                etaSeconds: 540,
                etaAt: DateTime.utc(2026, 12, 2, 10, 26),
                offRoute: false,
                arrived: false,
              ),
            ),
          ),
        ),
        vehicleLocationPollingIntervalProvider.overrideWithValue(
          const Duration(hours: 1),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: TrackLineShell(
            location: '/route-map',
            child: RouteMapScreen(tileProvider: _TestTileProvider()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final mapRect = tester.getRect(find.byType(FlutterMap));
    expect(mapRect.height, greaterThan(140));
  });
}

Future<ProviderContainer> _pumpMapScreen(
  WidgetTester tester, {
  required RouteRepository repository,
  TileProvider? tileProvider,
  VehicleLocationRepository? locationRepository,
  Duration pollingInterval = const Duration(hours: 1),
}) async {
  final container = ProviderContainer(
    overrides: [
      routeRepositoryProvider.overrideWithValue(repository),
      if (locationRepository != null) ...[
        authControllerProvider.overrideWith(_AuthenticatedAuthController.new),
        vehicleLocationRepositoryProvider.overrideWithValue(locationRepository),
        vehicleLocationPollingIntervalProvider.overrideWithValue(
          pollingInterval,
        ),
      ],
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: RouteMapScreen(tileProvider: tileProvider),
      ),
    ),
  );
  await tester.pump();
  return container;
}

LatLng _vehicleMarkerPoint(WidgetTester tester) {
  for (final layer in tester.widgetList<MarkerLayer>(
    find.byType(MarkerLayer),
  )) {
    for (final marker in layer.markers) {
      if (marker.key == const ValueKey('current-vehicle-location')) {
        return marker.point;
      }
    }
  }
  throw StateError('The current vehicle marker is not present on the map.');
}

class _FakeRouteRepository implements RouteRepository {
  _FakeRouteRepository(this._fetch);

  final Future<AssignedRoute?> Function() _fetch;

  @override
  Future<AssignedRoute?> getAssignedRoute() => _fetch();

  @override
  Future<List<RouteSummary>> listRoutes() async => const [];

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async =>
      const RouteSelectionResult();
}

class _FakeVehicleLocationRepository implements VehicleLocationRepository {
  const _FakeVehicleLocationRepository(this._fetch);

  final Future<VehicleLocation> Function() _fetch;

  @override
  Future<VehicleLocation> getCurrentLocation() => _fetch();
}

class _AuthenticatedAuthController extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.authenticated);
}

class _TestTileProvider extends TileProvider {
  static final _pixel = Uint8List.fromList(
    base64.decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNQaPj/HwAFAgKfdqhGyQAAAABJRU5ErkJggg==',
    ),
  );

  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) {
    return MemoryImage(_pixel);
  }
}

AssignedRoute _routeWithValidPoints() => const AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [
        AssignedRoutePoint(seq: 1, lat: 13.0827, lng: 80.2707),
        AssignedRoutePoint(seq: 2, lat: 13.09, lng: 80.28),
        AssignedRoutePoint(seq: 3, lat: 13.1, lng: 80.3),
      ],
    );

AssignedRoute _routeWithInvalidPoints() => const AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [
        AssignedRoutePoint(seq: 1, lat: double.nan, lng: 80.0),
        AssignedRoutePoint(seq: 2, lat: 13, lng: 181),
      ],
    );
