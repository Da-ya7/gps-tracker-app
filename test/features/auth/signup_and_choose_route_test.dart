import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/router.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/core/network/api_client.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/auth/data/current_user.dart';
import 'package:gps_tracker_app/features/auth/presentation/signup_screen.dart';
import 'package:gps_tracker_app/features/dashboard/application/dashboard_providers.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
import 'package:gps_tracker_app/features/route/data/route_summary.dart';
import 'package:gps_tracker_app/features/route/presentation/choose_route_screen.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_tracking_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location_repository.dart';
import 'package:gps_tracker_app/features/vehicle/data/assigned_vehicle.dart';
import 'package:gps_tracker_app/features/vehicle/data/vehicle_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/auth_test_harness.dart';
import '../../helpers/mock_http_client_adapter.dart';

void main() {
  testWidgets('sign-up screen shows validation messages and strength hint',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_UnauthenticatedAuthController.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SignUpScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('signup-button')));
    await tester.tap(find.byKey(const Key('signup-button')));
    await tester.pump();
    expect(find.text('Please enter your name.'), findsOneWidget);
    expect(find.text('Please enter your email.'), findsOneWidget);
    expect(find.text('Please enter a password.'), findsOneWidget);
    expect(find.text('Please confirm your password.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('signup-email-field')), 'bad');
    await tester.enterText(
      find.byKey(const Key('signup-password-field')),
      'short',
    );
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 8 characters.'),
      findsOneWidget,
    );
    expect(find.textContaining('Weak'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('signup-password-field')),
      'a' * 73,
    );
    await tester.pump();
    expect(
      find.text('Password must be at most 72 bytes.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('signup-password-field')),
      'StrongPass123!',
    );
    await tester.enterText(
      find.byKey(const Key('signup-confirm-field')),
      'MismatchPass123!',
    );
    await tester.pump();
    expect(find.text('Strong password'), findsOneWidget);
    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('successful sign-up auto-logs in and navigates to /choose-route',
      (tester) async {
    var hasAssignment = false;
    final storage = MemoryTokenStorage();
    final harness = _createFlowHarness(
      storage: storage,
      responseHandler: (options) {
        if (options.path == '/api/v1/auth/register') {
          return _json(
            {'access_token': 'new-user-jwt', 'token_type': 'bearer'},
            statusCode: 201,
          );
        }
        if (options.path == '/api/v1/auth/me') {
          return _json({
            'id': 5,
            'email': 'rider@example.com',
            'name': 'R. Krishnan',
            'is_active': true,
            'created_at': '2026-12-02T06:00:00Z',
          });
        }
        if (options.path == '/api/v1/me/route') {
          if (!hasAssignment) {
            return _json(
              {'detail': 'No assignment found for the current user'},
              statusCode: 404,
            );
          }
          return _json({
            'id': 1,
            'name': 'OMR Express',
            'description': 'Morning tech park corridor',
            'start_name': 'Pallikaranai',
            'end_name': 'Tharamani',
            'points': [
              {'seq': 1, 'lat': 12.95, 'lng': 80.21},
              {'seq': 2, 'lat': 12.99, 'lng': 80.24},
            ],
          });
        }
        if (options.path == '/api/v1/routes') {
          return ResponseBody.fromString(
            jsonEncode([
              {
                'id': 1,
                'name': 'OMR Express',
                'description': 'Morning tech park corridor',
                'start_name': 'Pallikaranai',
                'end_name': 'Tharamani',
                'point_count': 6,
                'vehicle_count': 2,
              },
            ]),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        if (options.path == '/api/v1/me/assignment') {
          hasAssignment = true;
          return _json(
            {
              'route': {
                'id': 1,
                'name': 'OMR Express',
                'description': 'Morning tech park corridor',
                'start_name': 'Pallikaranai',
                'end_name': 'Tharamani',
                'points': [
                  {'seq': 1, 'lat': 12.95, 'lng': 80.21},
                  {'seq': 2, 'lat': 12.99, 'lng': 80.24},
                ],
              },
              'vehicle': {'id': 1, 'code': 'BUS-1', 'plate': 'TN-01-AB-1234'},
            },
            statusCode: 201,
          );
        }
        if (options.path == '/api/v1/me/vehicle') {
          return _json({'id': 1, 'code': 'BUS-1', 'plate': 'TN-01-AB-1234'});
        }
        if (options.path == '/api/v1/me/vehicle/location') {
          return _json({
            'vehicle_id': 'BUS-1',
            'latitude': 12.96,
            'longitude': 80.22,
            'speed': 25.0,
            'timestamp': null,
            'status': 'online',
          });
        }
        return _json({'detail': 'Not found'}, statusCode: 404);
      },
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    final router = harness.container.read(appRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: harness.container,
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate from Login -> Create account -> Sign up.
    await tester.ensureVisible(find.byKey(const Key('create-account-link')));
    await tester.tap(find.byKey(const Key('create-account-link')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('signup-button')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('signup-name-field')),
      'R. Krishnan',
    );
    await tester.enterText(
      find.byKey(const Key('signup-email-field')),
      'rider@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('signup-password-field')),
      'StrongPass123!',
    );
    await tester.enterText(
      find.byKey(const Key('signup-confirm-field')),
      'StrongPass123!',
    );
    await tester.ensureVisible(find.byKey(const Key('signup-button')));
    await tester.ensureVisible(find.byKey(const Key('signup-button')));
    await tester.tap(find.byKey(const Key('signup-button')));
    await tester.pumpAndSettle();

    expect(storage.token, 'new-user-jwt');
    expect(find.text('Choose your route'), findsOneWidget);
    expect(find.text('OMR Express'), findsOneWidget);

    // Continue stays disabled until a route is selected.
    var continueButton = tester.widget<FilledButton>(
      find.byKey(const Key('choose-route-continue-button')),
    );
    expect(continueButton.onPressed, isNull);

    // Select a route and tap Continue -> navigates to /session.
    await tester.tap(find.byKey(const Key('route-card-1')));
    await tester.pumpAndSettle();

    continueButton = tester.widget<FilledButton>(
      find.byKey(const Key('choose-route-continue-button')),
    );
    expect(continueButton.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('choose-route-continue-button')));
    await tester.pumpAndSettle();

    expect(find.text('BUS-1'), findsOneWidget);
  });

  testWidgets('choose route handles error + retry and empty state',
      (tester) async {
    var shouldFail = true;
    var emptyNext = false;
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedInAuthController.new),
        routeRepositoryProvider.overrideWithValue(
          _TestRouteRepo(
            hasAssignment: () => false,
            routes: () async {
              if (shouldFail) {
                throw StateError('load failure');
              }
              if (emptyNext) return const [];
              return _sampleRoutes;
            },
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ChooseRouteScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Could not load available routes. Please try again.'),
      findsOneWidget,
    );

    shouldFail = false;
    emptyNext = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No routes available. Contact support'), findsOneWidget);

    emptyNext = false;
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('OMR Express'), findsOneWidget);
  });

  testWidgets(
      'choose route handles 409 no vehicle on card and 409 already selected',
      (tester) async {
    var alreadySelected = false;
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedInAuthController.new),
        vehicleRepositoryProvider.overrideWithValue(_TestVehicleRepo()),
        routeRepositoryProvider.overrideWithValue(
          _ConflictRouteRepo(() => alreadySelected),
        ),
        vehicleLocationRepositoryProvider.overrideWithValue(_TestLocationRepo()),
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
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose your route'), findsOneWidget);

    await tester.tap(find.byKey(const Key('route-card-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('choose-route-continue-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('No vehicle available for this route yet'),
      findsOneWidget,
    );
    expect(find.text('Choose your route'), findsOneWidget);

    alreadySelected = true;
    await tester.tap(find.byKey(const Key('choose-route-continue-button')));
    await tester.pumpAndSettle();
    expect(find.text('BUS-1'), findsOneWidget);
  });

  testWidgets(
      'signup and choose-route render without overflow at 360, 390, 768, 1440',
      (tester) async {
    for (final width in const [360.0, 390.0, 768.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;

      final container = ProviderContainer(
        overrides: [
          authControllerProvider
              .overrideWith(_UnauthenticatedAuthController.new),
          routeRepositoryProvider.overrideWithValue(
            _TestRouteRepo(
              hasAssignment: () => false,
              routes: () async => _sampleRoutes,
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SignUpScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('signup-button')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ChooseRouteScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Choose your route'), findsOneWidget);
      expect(tester.takeException(), isNull);

      container.dispose();
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

class _FlowHarness {
  _FlowHarness({
    required this.container,
    required this.apiClient,
  });

  final ProviderContainer container;
  final ApiClient apiClient;

  void dispose() {
    apiClient.dio.close(force: true);
    container.dispose();
  }
}

_FlowHarness _createFlowHarness({
  required MemoryTokenStorage storage,
  required MockResponseHandler responseHandler,
}) {
  late ProviderContainer container;
  final apiClient = ApiClient(
    baseUrl: 'http://unit.test',
    tokenStorage: storage,
    onUnauthorized: () =>
        container.read(authControllerProvider.notifier).handleUnauthorized(),
  );
  apiClient.dio.httpClientAdapter = MockHttpClientAdapter(responseHandler);
  container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      apiClientProvider.overrideWithValue(apiClient),
      vehicleLocationPollingIntervalProvider
          .overrideWithValue(const Duration(hours: 1)),
    ],
  );
  return _FlowHarness(container: container, apiClient: apiClient);
}

const _sampleRoutes = [
  RouteSummary(
    id: 1,
    name: 'OMR Express',
    description: 'Morning tech park corridor',
    startName: 'Pallikaranai',
    endName: 'Tharamani',
    pointCount: 6,
    vehicleCount: 2,
  ),
  RouteSummary(
    id: 2,
    name: 'Velachery Shuttle',
    description: 'Peak-hour metro feeder',
    startName: 'Velachery',
    endName: 'Guindy',
    pointCount: 4,
    vehicleCount: 1,
  ),
];

const _sampleAssignedRoute = AssignedRoute(
  id: 1,
  name: 'OMR Express',
  description: 'Morning tech park corridor',
  startName: 'Pallikaranai',
  endName: 'Tharamani',
  points: [
    AssignedRoutePoint(seq: 1, lat: 12.95, lng: 80.21),
    AssignedRoutePoint(seq: 2, lat: 12.99, lng: 80.24),
  ],
);

class _UnauthenticatedAuthController extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.unauthenticated);
}

class _SignedInAuthController extends AuthController {
  @override
  AuthState build() => AuthState(
        status: AuthStatus.authenticated,
        currentUser: CurrentUser(
          id: 5,
          email: 'rider@example.com',
          name: 'R. Krishnan',
          isActive: true,
          createdAt: DateTime.utc(2026, 12, 2),
        ),
      );
}

class _TestVehicleRepo implements VehicleRepository {
  @override
  Future<AssignedVehicle?> getAssignedVehicle() async =>
      const AssignedVehicle(id: 1, code: 'BUS-1', plate: 'TN-01-AB-1234');
}

class _TestLocationRepo implements VehicleLocationRepository {
  @override
  Future<VehicleLocation> getCurrentLocation() async => const VehicleLocation(
        vehicleId: 'BUS-1',
        latitude: 12.96,
        longitude: 80.22,
        speed: 25,
        timestamp: null,
        status: VehicleLocationStatus.online,
      );
}

class _TestRouteRepo implements RouteRepository {
  _TestRouteRepo({
    required this.hasAssignment,
    required this.routes,
  });

  final bool Function() hasAssignment;
  final Future<List<RouteSummary>> Function() routes;

  @override
  Future<AssignedRoute?> getAssignedRoute() async =>
      hasAssignment() ? _sampleAssignedRoute : null;

  @override
  Future<List<RouteSummary>> listRoutes() => routes();

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async =>
      const RouteSelectionResult(route: _sampleAssignedRoute);
}

class _ConflictRouteRepo implements RouteRepository {
  _ConflictRouteRepo(this._alreadySelected);

  final bool Function() _alreadySelected;

  @override
  Future<AssignedRoute?> getAssignedRoute() async => null;

  @override
  Future<List<RouteSummary>> listRoutes() async => _sampleRoutes;

  @override
  Future<RouteSelectionResult> selectRoute(int routeId) async {
    throw ApiException(
      kind: ApiFailureKind.conflict,
      message: _alreadySelected()
          ? 'Route already selected'
          : 'No vehicle available for this route yet',
      statusCode: 409,
    );
  }
}

ResponseBody _json(Map<String, Object?> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}
