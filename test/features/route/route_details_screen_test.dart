import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/router.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/auth/data/current_user.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
import 'package:gps_tracker_app/features/route/data/route_summary.dart';
import 'package:gps_tracker_app/features/route/presentation/route_details_screen.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_tracking_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location_repository.dart';
import 'package:gps_tracker_app/features/vehicle/data/assigned_vehicle.dart';
import 'package:gps_tracker_app/features/vehicle/data/vehicle_repository.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows loading while the route request is pending',
      (tester) async {
    final request = Completer<AssignedRoute?>();
    await _pumpRouteScreen(
      tester,
      repository: _FakeRouteRepository(() => request.future),
    );

    expect(find.bySemanticsLabel('Loading assigned route'), findsOneWidget);
    request.complete(null);
  });

  testWidgets('displays route fields and points in backend order',
      (tester) async {
    await _pumpRouteScreen(
      tester,
      repository: _FakeRouteRepository(() async => _routeWithOrderedPoints()),
    );
    await tester.pumpAndSettle();

    expect(find.text('North Loop'), findsOneWidget);
    expect(find.text('Route ID 12'), findsOneWidget);
    expect(find.text('The route description'), findsOneWidget);
    expect(find.text('Depot'), findsOneWidget);
    expect(find.text('Terminal'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Point 2'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Latitude: 13.0827'), findsOneWidget);
    expect(find.text('Longitude: 80.2707'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Point 8')).dy,
      lessThan(tester.getTopLeft(find.text('Point 2')).dy),
    );
  });

  testWidgets('shows the empty state when no route is assigned',
      (tester) async {
    await _pumpRouteScreen(
      tester,
      repository: _FakeRouteRepository(() async => null),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No route is currently assigned to your account.'),
      findsOneWidget,
    );
  });

  testWidgets('shows an empty-points message for a route with no points',
      (tester) async {
    final route = _routeWithOrderedPoints();
    await _pumpRouteScreen(
      tester,
      repository: _FakeRouteRepository(
        () async => AssignedRoute(
          id: route.id,
          name: route.name,
          description: route.description,
          startName: route.startName,
          endName: route.endName,
          points: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('No route points are available for this route.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('No route points are available for this route.'),
      findsOneWidget,
    );
  });

  testWidgets('shows an error and retries the route request', (tester) async {
    var requestCount = 0;
    await _pumpRouteScreen(
      tester,
      repository: _FakeRouteRepository(() async {
        requestCount++;
        if (requestCount == 1) {
          throw const ApiException(
            kind: ApiFailureKind.connection,
            message: 'Cannot reach the server.',
          );
        }
        return _routeWithOrderedPoints();
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cannot reach the server.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(requestCount, 2);
    expect(find.text('North Loop'), findsOneWidget);
  });

  testWidgets('dashboard navigation opens route details and returns back',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedInController.new),
        vehicleRepositoryProvider.overrideWithValue(_FakeVehicleRepository()),
        routeRepositoryProvider.overrideWithValue(
          _FakeRouteRepository(() async => _routeWithoutPoints()),
        ),
        vehicleLocationRepositoryProvider
            .overrideWithValue(_IdleLocationRepository()),
        vehicleLocationPollingIntervalProvider
            .overrideWithValue(const Duration(hours: 1)),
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

    await tester.tap(find.text('Route'));
    await tester.pumpAndSettle();
    expect(find.text('North Loop'), findsOneWidget);

    final viewOnMapButton = find.text('View on map');
    await tester.scrollUntilVisible(
      viewOnMapButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(viewOnMapButton);
    await tester.pumpAndSettle();
    expect(find.text('Assigned route map'), findsOneWidget);
    expect(
      find.text('This route has no valid coordinates to display.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Back to route details'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('North Loop'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('North Loop'), findsOneWidget);

    await tester.tap(find.text('Live'));
    await tester.pumpAndSettle();
    expect(find.text('BUS-7'), findsOneWidget);
  });
}

Future<ProviderContainer> _pumpRouteScreen(
  WidgetTester tester, {
  required RouteRepository repository,
}) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(_SignedInController.new),
      vehicleRepositoryProvider.overrideWithValue(_FakeVehicleRepository()),
      routeRepositoryProvider.overrideWithValue(repository),
      vehicleLocationRepositoryProvider
          .overrideWithValue(_IdleLocationRepository()),
      vehicleLocationPollingIntervalProvider
          .overrideWithValue(const Duration(hours: 1)),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const RouteDetailsScreen(),
      ),
    ),
  );
  await tester.pump();
  return container;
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

class _FakeVehicleRepository implements VehicleRepository {
  @override
  Future<AssignedVehicle?> getAssignedVehicle() async =>
      const AssignedVehicle(id: 7, code: 'BUS-7', plate: 'ABC-123');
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

AssignedRoute _routeWithOrderedPoints() => const AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: 'The route description',
      startName: 'Depot',
      endName: 'Terminal',
      points: [
        AssignedRoutePoint(seq: 8, lat: 13.0827, lng: 80.2707),
        AssignedRoutePoint(seq: 2, lat: 13.09, lng: 80.28),
      ],
    );

AssignedRoute _routeWithoutPoints() => const AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [],
    );
