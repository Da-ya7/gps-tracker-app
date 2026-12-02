import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/design/design.dart';
import 'package:gps_tracker_app/app/router.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/auth/data/current_user.dart';
import 'package:gps_tracker_app/features/auth/presentation/login_screen.dart';
import 'package:gps_tracker_app/features/auth/presentation/session_error_screen.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
import 'package:gps_tracker_app/features/route/data/route_summary.dart';
import 'package:gps_tracker_app/features/route/presentation/route_details_screen.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_history_provider.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_tracking_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/gps_history_record.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_history_repository.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location_repository.dart';
import 'package:gps_tracker_app/features/tracking/presentation/gps_history_screen.dart';
import 'package:gps_tracker_app/features/vehicle/data/assigned_vehicle.dart';
import 'package:gps_tracker_app/features/vehicle/data/vehicle_repository.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('design system primitives render in light and dark themes',
      (tester) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: const [
                  StatusBadge(label: 'Online', tone: StatusBadgeTone.live),
                  SizedBox(height: AppSpacing.sm),
                  MetricTile(
                    label: 'Speed',
                    value: '35.0',
                    unit: 'km/h',
                    icon: Icons.speed_rounded,
                  ),
                  SizedBox(height: AppSpacing.sm),
                  SectionCard(
                    title: 'Card',
                    child: AppSkeleton(height: 24),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  EmptyState(message: 'Nothing here'),
                  SizedBox(height: AppSpacing.sm),
                  ErrorState(message: 'Offline connection'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ONLINE'), findsOneWidget);
      expect(find.text('35.0'), findsOneWidget);
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Offline connection'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  for (final width in const [390.0, 768.0, 1440.0]) {
    testWidgets('shell and screens render cleanly at ${width.toInt()}px width',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(_SignedInAuthController.new),
          vehicleRepositoryProvider.overrideWithValue(_TestVehicleRepo()),
          routeRepositoryProvider.overrideWithValue(_TestRouteRepo()),
          vehicleLocationRepositoryProvider
              .overrideWithValue(_TestLocationRepo()),
          vehicleLocationPollingIntervalProvider
              .overrideWithValue(const Duration(hours: 1)),
          vehicleHistoryRepositoryProvider.overrideWithValue(_TestHistoryRepo()),
        ],
      );
      addTearDown(container.dispose);

      // 1. Login at this width (desktop split at 1440, stacked at 390/768).
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.system,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-button')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Session Error at this width.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SessionErrorScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not verify your session'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. ShellRoute navigation at this width.
      final router = container.read(appRouterProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
          ),
        ),
      );
      await tester.pumpAndSettle();

      if (width < 900) {
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
      } else {
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.text('Live'), findsWidgets);
        expect(find.text('Route'), findsWidgets);
        expect(find.text('History'), findsWidgets);
      }
      expect(tester.takeException(), isNull);

      // Navigate across ShellRoute tabs just like clicking in Chrome.
      await tester.tap(find.text('Route').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('History').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Live').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 4. Standalone RouteDetails & GpsHistory & Dashboard with mock tiles.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: DashboardScreen(tileProvider: _TestTileProvider()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('BUS-001'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: RouteDetailsScreen(tileProvider: _TestTileProvider()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('OMR Corridor'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: GpsHistoryScreen(tileProvider: _TestTileProvider()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load history'));
      await tester.pumpAndSettle();
      expect(find.text('Recorded GPS points (2)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

class _SignedInAuthController extends AuthController {
  @override
  AuthState build() => AuthState(
        status: AuthStatus.authenticated,
        currentUser: CurrentUser(
          id: 1,
          email: 'driver@trackline.internal',
          name: 'R. Krishnan',
          isActive: true,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );
}

class _TestVehicleRepo implements VehicleRepository {
  @override
  Future<AssignedVehicle?> getAssignedVehicle() async =>
      const AssignedVehicle(id: 1, code: 'BUS-001', plate: 'TN-01-AB-1234');
}

class _TestRouteRepo implements RouteRepository {
  @override
  Future<AssignedRoute?> getAssignedRoute() async => const AssignedRoute(
        id: 204,
        name: 'OMR Corridor',
        description: 'Express shuttle corridor',
        startName: 'Pallikaranai',
        endName: 'Tharamani',
        points: [
          AssignedRoutePoint(seq: 1, lat: 12.949024, lng: 80.209334),
          AssignedRoutePoint(seq: 2, lat: 12.969600, lng: 80.225600),
          AssignedRoutePoint(seq: 3, lat: 12.990190, lng: 80.241877),
        ],
      );

  @override
  Future<List<RouteSummary>> listRoutes() async => const [];

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async =>
      const RouteSelectionResult();
}

class _TestLocationRepo implements VehicleLocationRepository {
  @override
  Future<VehicleLocation> getCurrentLocation() async => VehicleLocation(
        vehicleId: 'BUS-001',
        latitude: 12.969600,
        longitude: 80.225600,
        speed: 35.0,
        timestamp: DateTime.utc(2026, 3, 1, 12, 2),
        status: VehicleLocationStatus.online,
      );
}

class _TestHistoryRepo implements VehicleHistoryRepository {
  @override
  Future<GpsHistoryPage> getHistory({
    required DateTime from,
    required DateTime to,
    required int limit,
    required int offset,
  }) async {
    return GpsHistoryPage(
      items: [
        GpsHistoryRecord(
          latitude: 12.949024,
          longitude: 80.209334,
          speed: 28.0,
          timestamp: DateTime.utc(2026, 3, 1, 11, 48),
        ),
        GpsHistoryRecord(
          latitude: 12.969600,
          longitude: 80.225600,
          speed: 35.0,
          timestamp: DateTime.utc(2026, 3, 1, 12, 2),
        ),
      ],
      limit: limit,
      offset: offset,
    );
  }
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
