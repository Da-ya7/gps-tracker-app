import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/router.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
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

  testWidgets('authenticated users are redirected away from login',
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

    expect(find.text('Live'), findsWidgets);

    router.go('/login');
    await tester.pumpAndSettle();

    expect(find.text('Live'), findsWidgets);
    expect(find.byKey(const Key('login-button')), findsNothing);
  });

  testWidgets('unauthenticated users cannot access protected routes',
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

    for (final location in ['/route-details', '/route-map', '/gps-history']) {
      router.go(location);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login-button')), findsOneWidget);
      expect(find.text('You are signed in.'), findsNothing);
    }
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
