import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/route/application/route_providers.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:gps_tracker_app/features/route/data/route_repository.dart';
import 'package:gps_tracker_app/features/route/presentation/route_map_screen.dart';

void main() {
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

    final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(
      tileLayer.urlTemplate,
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    );
  });
}

Future<void> _pumpMapScreen(
  WidgetTester tester, {
  required RouteRepository repository,
  TileProvider? tileProvider,
}) async {
  final container = ProviderContainer(
    overrides: [
      routeRepositoryProvider.overrideWithValue(repository),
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
}

class _FakeRouteRepository implements RouteRepository {
  _FakeRouteRepository(this._fetch);

  final Future<AssignedRoute?> Function() _fetch;

  @override
  Future<AssignedRoute?> getAssignedRoute() => _fetch();
}

class _TestTileProvider extends TileProvider {
  static final _pixel = Uint8List.fromList(
    base64.decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/rS8AAAAASUVORK5CYII=',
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
