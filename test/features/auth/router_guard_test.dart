import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/router.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
import 'package:gps_tracker_app/features/route/data/route_summary.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_tracking_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location_repository.dart';
import 'package:gps_tracker_app/features/vehicle/data/assigned_vehicle.dart';
import 'package:gps_tracker_app/features/vehicle/data/vehicle_repository.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('initializing state shows only the session loading screen',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    expect(find.bySemanticsLabel('Checking saved session'), findsOneWidget);
    expect(find.byKey(const Key('login-button')), findsNothing);
    expect(find.text('You are signed in.'), findsNothing);
  });

  testWidgets(
      'authenticated users with assignment go to /session and cannot visit login, signup, or choose-route',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_AuthenticatedController.new),
        vehicleRepositoryProvider.overrideWithValue(_EmptyVehicleRepository()),
        routeRepositoryProvider.overrideWithValue(_AssignedRouteRepository()),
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
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live'), findsWidgets);

    for (final blockedPath in ['/login', '/signup', '/choose-route']) {
      router.go(blockedPath);
      await tester.pumpAndSettle();

      expect(find.text('Live'), findsWidgets);
      expect(find.byKey(const Key('login-button')), findsNothing);
      expect(find.byKey(const Key('signup-button')), findsNothing);
      expect(find.text('Choose your route'), findsNothing);
    }
  });

  testWidgets(
      'authenticated users without assignment are sent to /choose-route from any path',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_AuthenticatedController.new),
        vehicleRepositoryProvider.overrideWithValue(_EmptyVehicleRepository()),
        routeRepositoryProvider.overrideWithValue(_EmptyRouteRepository()),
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
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose your route'), findsOneWidget);

    for (final blockedPath in [
      '/session',
      '/route-details',
      '/route-map',
      '/gps-history',
      '/login',
      '/signup',
    ]) {
      router.go(blockedPath);
      await tester.pumpAndSettle();

      expect(find.text('Choose your route'), findsOneWidget);
      expect(find.byKey(const Key('login-button')), findsNothing);
      expect(find.byKey(const Key('signup-button')), findsNothing);
    }
  });

  testWidgets('unauthenticated users can access /login and /signup only',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_UnauthenticatedController.new),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-button')), findsOneWidget);

    router.go('/signup');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('signup-button')), findsOneWidget);

    for (final location in [
      '/choose-route',
      '/session',
      '/route-details',
      '/route-map',
      '/gps-history',
    ]) {
      router.go(location);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login-button')), findsOneWidget);
    }
  });

  testWidgets(
      'assignment status error shows session error with Retry and recovers without misrouting to choose-route',
      (tester) async {
    var shouldFail = true;
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_AuthenticatedController.new),
        routeRepositoryProvider.overrideWithValue(
          _SwitchableRouteRepository(() async {
            if (shouldFail) {
              throw const ApiException(
                kind: ApiFailureKind.server,
                message: 'Assignment check failed',
                statusCode: 500,
              );
            }
            return null;
          }),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not verify your session'), findsOneWidget);
    expect(find.text('Assignment check failed'), findsOneWidget);
    expect(find.text('Choose your route'), findsNothing);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Choose your route'), findsOneWidget);
  });
}

class _AuthenticatedController extends AuthController {
  @override
  AuthState build() =>
      const AuthState(status: AuthStatus.authenticated);
}

class _UnauthenticatedController extends AuthController {
  @override
  AuthState build() =>
      const AuthState(status: AuthStatus.unauthenticated);
}

class _EmptyVehicleRepository implements VehicleRepository {
  @override
  Future<AssignedVehicle?> getAssignedVehicle() async => null;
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

class _AssignedRouteRepository implements RouteRepository {
  @override
  Future<AssignedRoute?> getAssignedRoute() async => const AssignedRoute(
        id: 1,
        name: 'Corridor 1',
        description: null,
        startName: 'Start',
        endName: 'End',
        points: [AssignedRoutePoint(seq: 1, lat: 13.0, lng: 80.2)],
      );

  @override
  Future<List<RouteSummary>> listRoutes() async => const [];

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async =>
      const RouteSelectionResult();
}

class _SwitchableRouteRepository implements RouteRepository {
  _SwitchableRouteRepository(this._onGetAssignedRoute);

  final Future<AssignedRoute?> Function() _onGetAssignedRoute;

  @override
  Future<AssignedRoute?> getAssignedRoute() => _onGetAssignedRoute();

  @override
  Future<List<RouteSummary>> listRoutes() async => const [];

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async =>
      const RouteSelectionResult();
}

class _IdleLocationRepository implements VehicleLocationRepository {
  @override
  Future<VehicleLocation> getCurrentLocation() async => const VehicleLocation(
        vehicleId: 'BUS-1',
        latitude: null,
        longitude: null,
        speed: null,
        timestamp: null,
        status: VehicleLocationStatus.offline,
      );
}
