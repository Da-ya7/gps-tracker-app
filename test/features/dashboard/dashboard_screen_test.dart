import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/auth/data/current_user.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/dashboard/presentation/dashboard_screen.dart';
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
  testWidgets('shows a loading state while the vehicle request is pending',
      (tester) async {
    final request = Completer<AssignedVehicle?>();
    await _pumpDashboard(
      tester,
      repository: _FakeVehicleRepository(() => request.future),
    );

    expect(find.bySemanticsLabel('Loading assigned vehicle'), findsOneWidget);
    request.complete(null);
  });

  testWidgets('displays the authenticated user and assigned vehicle',
      (tester) async {
    await _pumpDashboard(
      tester,
      repository: _FakeVehicleRepository(
        () async => const AssignedVehicle(
          id: 7,
          code: 'BUS-7',
          plate: 'ABC-123',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ABC-123'), findsOneWidget);
    expect(find.text('BUS-7'), findsOneWidget);

    final scrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Test Driver'),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Test Driver'), findsOneWidget);
    expect(find.text('driver@example.com'), findsOneWidget);
  });

  testWidgets('shows a clear empty state when no vehicle is assigned',
      (tester) async {
    await _pumpDashboard(
      tester,
      repository: _FakeVehicleRepository(() async => null),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No vehicle is currently assigned to your account.'),
      findsOneWidget,
    );
  });

  testWidgets('shows an API error and retries the vehicle request',
      (tester) async {
    var requestCount = 0;
    await _pumpDashboard(
      tester,
      repository: _FakeVehicleRepository(() async {
        requestCount++;
        if (requestCount == 1) {
          throw const ApiException(
            kind: ApiFailureKind.connection,
            message: 'Cannot reach the server.',
          );
        }
        return const AssignedVehicle(
          id: 7,
          code: 'BUS-7',
          plate: 'ABC-123',
        );
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cannot reach the server.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(requestCount, 2);
    expect(find.text('ABC-123'), findsOneWidget);
  });

  testWidgets('logout button calls the existing authentication logout',
      (tester) async {
    final container = await _pumpDashboard(
      tester,
      repository: _FakeVehicleRepository(() async => null),
    );
    await tester.pumpAndSettle();

    final logoutText = find.text('Log out');
    await tester.scrollUntilVisible(
      logoutText,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(logoutText);
    await tester.pumpAndSettle();

    final controller = container.read(authControllerProvider.notifier)
        as _DashboardAuthController;
    expect(controller.logoutCalled, isTrue);
    expect(
      container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
  });

  testWidgets('renders RouteProgressCard cleanly on mobile and desktop',
      (tester) async {
    for (final width in const [360.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;

      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(_DashboardAuthController.new),
          vehicleRepositoryProvider.overrideWithValue(
            _FakeVehicleRepository(
              () async => const AssignedVehicle(
                id: 7,
                code: 'BUS-7',
                plate: 'ABC-123',
              ),
            ),
          ),
          routeRepositoryProvider.overrideWithValue(_EmptyRouteRepository()),
          vehicleLocationRepositoryProvider.overrideWithValue(
            _IdleLocationRepository(
              location: VehicleLocation(
                vehicleId: 'BUS-7',
                latitude: 13.0827,
                longitude: 80.2707,
                speed: 28.4,
                timestamp: DateTime.utc(2026, 12, 2, 6, 30),
                status: VehicleLocationStatus.online,
                routeProgress: RouteProgress(
                  percent: 62.4,
                  distanceTotalKm: 14.82,
                  distanceTravelledKm: 9.25,
                  distanceRemainingKm: 5.57,
                  avgSpeedKmh: 28.4,
                  etaSeconds: 480,
                  etaAt: DateTime.utc(2026, 12, 2, 6, 44, 10),
                  offRoute: false,
                  distanceFromRouteM: 18.2,
                  arrived: false,
                ),
              ),
            ),
          ),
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
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('62%'), findsOneWidget);
      expect(find.text('5.6 km left'), findsOneWidget);
      expect(find.text('ETA 8 min'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<ProviderContainer> _pumpDashboard(
  WidgetTester tester, {
  required VehicleRepository repository,
}) async {
  final container = ProviderContainer(
    overrides: [
      authControllerProvider.overrideWith(_DashboardAuthController.new),
      vehicleRepositoryProvider.overrideWithValue(repository),
      routeRepositoryProvider.overrideWithValue(_EmptyRouteRepository()),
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
        home: const DashboardScreen(),
      ),
    ),
  );
  await tester.pump();
  return container;
}

class _DashboardAuthController extends AuthController {
  bool logoutCalled = false;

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

  @override
  Future<void> logout() async {
    logoutCalled = true;
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

class _FakeVehicleRepository implements VehicleRepository {
  _FakeVehicleRepository(this._fetch);

  final Future<AssignedVehicle?> Function() _fetch;

  @override
  Future<AssignedVehicle?> getAssignedVehicle() => _fetch();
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
  _IdleLocationRepository({this.location});

  final VehicleLocation? location;

  @override
  Future<VehicleLocation> getCurrentLocation() async =>
      location ??
      const VehicleLocation(
        vehicleId: 'BUS-7',
        latitude: null,
        longitude: null,
        speed: null,
        timestamp: null,
        status: VehicleLocationStatus.offline,
      );
}
