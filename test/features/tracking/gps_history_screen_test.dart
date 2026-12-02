import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/router.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/core/map/single_world_crs.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/auth/data/current_user.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
import 'package:gps_tracker_app/features/route/data/route_summary.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_history_provider.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_tracking_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/gps_history_record.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_history_repository.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location_repository.dart';
import 'package:gps_tracker_app/features/tracking/presentation/gps_history_screen.dart';
import 'package:gps_tracker_app/features/vehicle/data/assigned_vehicle.dart';
import 'package:gps_tracker_app/features/vehicle/data/vehicle_repository.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('loads historical GPS data and plays, pauses, and resets',
      (tester) async {
    DateTime? requestedFrom;
    DateTime? requestedTo;
    await _pumpHistoryScreen(
      tester,
      repository: _FakeVehicleHistoryRepository(({
        required from,
        required to,
        required limit,
        required offset,
      }) async {
        requestedFrom = from;
        requestedTo = to;
        return GpsHistoryPage(
          items: [
            _record(0),
            _record(1),
            _record(2),
          ],
          limit: limit,
          offset: offset,
        );
      }),
    );

    expect(find.text('Custom Range'), findsOneWidget);
    expect(find.text('Load history'), findsOneWidget);
    await tester.tap(find.text('Load history'));
    await tester.pumpAndSettle();

    expect(requestedFrom, isNotNull);
    expect(requestedTo, isNotNull);
    expect(requestedFrom!.isUtc, isTrue);
    expect(requestedTo!.isUtc, isTrue);
    expect(find.text('3 GPS records · Page 1'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.crs, isA<SingleWorldEpsg3857>());
    expect(map.options.crs.replicatesWorldLongitude, isFalse);
    final polylineLayer =
        tester.widget<PolylineLayer>(find.byType(PolylineLayer));
    expect(polylineLayer.drawInSingleWorld, isTrue);
    expect(find.text('OpenStreetMap contributors'), findsOneWidget);
    expect(find.text('Recorded GPS points (3)'), findsOneWidget);
    expect(_playbackMarkerPoint(tester).latitude, 13);

    final playButton = find.byTooltip('Play journey');
    await tester.dragFrom(const Offset(10, 120), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(playButton);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(_playbackMarkerPoint(tester).latitude, 13.000001);

    await tester.tap(find.byTooltip('Pause journey'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(_playbackMarkerPoint(tester).latitude, 13.000001);

    await tester.tap(find.byTooltip('Reset journey'));
    await tester.pump();
    expect(_playbackMarkerPoint(tester).latitude, 13);

    await tester.ensureVisible(find.byType(FlutterMap));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(FlutterMap), const Offset(60, 20));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an empty state for an empty history response',
      (tester) async {
    await _pumpHistoryScreen(
      tester,
      repository: _FakeVehicleHistoryRepository(({
        required from,
        required to,
        required limit,
        required offset,
      }) async {
        return GpsHistoryPage(items: [], limit: limit, offset: offset);
      }),
    );

    await tester.tap(find.text('Load history'));
    await tester.pumpAndSettle();

    expect(
      find.text('No GPS history was found for this time range.'),
      findsOneWidget,
    );
    expect(find.byType(FlutterMap), findsNothing);
  });

  testWidgets('shows a history error and retry loads the records',
      (tester) async {
    var requestCount = 0;
    await _pumpHistoryScreen(
      tester,
      repository: _FakeVehicleHistoryRepository(({
        required from,
        required to,
        required limit,
        required offset,
      }) async {
        requestCount++;
        if (requestCount == 1) {
          throw const ApiException(
            kind: ApiFailureKind.connection,
            message: 'Cannot reach the server.',
          );
        }
        return GpsHistoryPage(
          items: [_record(0)],
          limit: limit,
          offset: offset,
        );
      }),
    );

    await tester.tap(find.text('Load history'));
    await tester.pumpAndSettle();
    expect(find.text('Cannot reach the server.'), findsOneWidget);
    expect(
      find.text('No GPS history was found for this time range.'),
      findsNothing,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(requestCount, 2);
    expect(find.text('1 GPS record · Page 1'), findsOneWidget);
  });

  testWidgets('dashboard navigation opens history and returns securely',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedInController.new),
        assignmentStatusProvider.overrideWith(_AssignedStatusController.new),
        vehicleRepositoryProvider.overrideWithValue(_FakeVehicleRepository()),
        routeRepositoryProvider.overrideWithValue(_EmptyRouteRepository()),
        vehicleLocationRepositoryProvider
            .overrideWithValue(_IdleLocationRepository()),
        vehicleLocationPollingIntervalProvider
            .overrideWithValue(const Duration(hours: 1)),
        vehicleHistoryRepositoryProvider.overrideWithValue(
          _FakeVehicleHistoryRepository(({
            required from,
            required to,
            required limit,
            required offset,
          }) async {
            return GpsHistoryPage(items: [], limit: limit, offset: offset);
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('BUS-7'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Load history'), findsOneWidget);

    await tester.tap(find.text('Live'));
    await tester.pumpAndSettle();
    expect(find.text('BUS-7'), findsOneWidget);
  });
}

Future<ProviderContainer> _pumpHistoryScreen(
  WidgetTester tester, {
  required VehicleHistoryRepository repository,
}) async {
  final container = ProviderContainer(
    overrides: [
      vehicleHistoryRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: GpsHistoryScreen(tileProvider: _TestTileProvider()),
      ),
    ),
  );
  await tester.pump();
  return container;
}

GpsHistoryRecord _record(int index) => GpsHistoryRecord(
      latitude: 13 + index / 1000000,
      longitude: 80 + index / 1000000,
      speed: 20 + index.toDouble(),
      timestamp: DateTime.utc(2026, 3, 1).add(Duration(seconds: index)),
    );

LatLng _playbackMarkerPoint(WidgetTester tester) {
  for (final layer in tester.widgetList<MarkerLayer>(
    find.byType(MarkerLayer),
  )) {
    for (final marker in layer.markers) {
      if (marker.key == const ValueKey('history-playback-marker')) {
        return marker.point;
      }
    }
  }
  throw StateError('The history playback marker is not present.');
}

class _FakeVehicleHistoryRepository implements VehicleHistoryRepository {
  const _FakeVehicleHistoryRepository(this._fetch);

  final Future<GpsHistoryPage> Function({
    required DateTime from,
    required DateTime to,
    required int limit,
    required int offset,
  }) _fetch;

  @override
  Future<GpsHistoryPage> getHistory({
    required DateTime from,
    required DateTime to,
    required int limit,
    required int offset,
  }) {
    return _fetch(
      from: from,
      to: to,
      limit: limit,
      offset: offset,
    );
  }
}

class _SignedInController extends AuthController {
  @override
  AuthState build() => AuthState(
        status: AuthStatus.authenticated,
        currentUser: CurrentUser(
          id: 42,
          email: 'driver@example.com',
          name: 'Test Driver',
          isActive: true,
          createdAt: DateTime.utc(2026, 1, 2),
        ),
      );
}

class _FakeVehicleRepository implements VehicleRepository {
  @override
  Future<AssignedVehicle?> getAssignedVehicle() async =>
      const AssignedVehicle(id: 7, code: 'BUS-7', plate: 'ABC-123');
}

class _AssignedStatusController extends AssignmentStatusController {
  @override
  bool build() => true;
}

class _EmptyRouteRepository implements RouteRepository {
  @override
  Future<AssignedRoute?> getAssignedRoute() async => null;

  @override
  Future<List<RouteSummary>> listRoutes() async => const [];

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async =>
      const RouteSelectionResult();
}

class _IdleLocationRepository implements VehicleLocationRepository {
  @override
  Future<VehicleLocation> getCurrentLocation() async => const VehicleLocation(
        vehicleId: 'BUS-7',
        latitude: null,
        longitude: null,
        speed: null,
        timestamp: null,
        status: VehicleLocationStatus.offline,
      );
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
