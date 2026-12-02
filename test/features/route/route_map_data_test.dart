import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/features/route/application/route_map_data.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('filters invalid points while preserving backend order', () {
    const route = AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [
        AssignedRoutePoint(seq: 4, lat: 13.0, lng: 80.0),
        AssignedRoutePoint(seq: 5, lat: double.nan, lng: 80.1),
        AssignedRoutePoint(seq: 6, lat: 91, lng: 80.2),
        AssignedRoutePoint(seq: 8, lat: 13.2, lng: 80.3),
        AssignedRoutePoint(seq: 11, lat: 13.4, lng: 80.5),
      ],
    );

    final mapData = RouteMapData.fromRoute(route);

    expect(mapData.points.map((point) => point.sequence), [4, 8, 11]);
    expect(
      mapData.points.map((point) => point.kind),
      [
        RouteMapPointKind.start,
        RouteMapPointKind.stop,
        RouteMapPointKind.destination,
      ],
    );
    expect(mapData.points[1].label, 'Stop 8');
    expect(
      mapData.polylinePoints,
      const [
        LatLng(13.0, 80.0),
        LatLng(13.2, 80.3),
        LatLng(13.4, 80.5),
      ],
    );
  });

  test('does not create a polyline for fewer than two valid points', () {
    const route = AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [
        AssignedRoutePoint(seq: 1, lat: 13.0, lng: 80.0),
        AssignedRoutePoint(seq: 2, lat: 13.2, lng: 181),
      ],
    );

    final mapData = RouteMapData.fromRoute(route);

    expect(mapData.points, hasLength(1));
    expect(mapData.points.single.kind, RouteMapPointKind.start);
    expect(mapData.polylinePoints, isEmpty);
  });

  test('returns empty map data for a route without points', () {
    const route = AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [],
    );

    final mapData = RouteMapData.fromRoute(route);

    expect(mapData.points, isEmpty);
    expect(mapData.polylinePoints, isEmpty);
  });

  test('estimates progress continuously between route waypoints', () {
    const route = AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [
        AssignedRoutePoint(seq: 1, lat: 13.0, lng: 80.0),
        AssignedRoutePoint(seq: 2, lat: 13.0, lng: 80.01),
        AssignedRoutePoint(seq: 3, lat: 13.0, lng: 80.02),
      ],
    );

    final progress = RouteMapData.fromRoute(route).progressAt(
      const LatLng(13.0, 80.015),
    );

    expect(progress, closeTo(0.75, 0.001));
  });

  test('returns zero progress when the route has no usable segments', () {
    const route = AssignedRoute(
      id: 12,
      name: 'North Loop',
      description: null,
      startName: 'Depot',
      endName: 'Terminal',
      points: [
        AssignedRoutePoint(seq: 1, lat: 13.0, lng: 80.0),
        AssignedRoutePoint(seq: 2, lat: 13.0, lng: 80.0),
      ],
    );

    expect(
      RouteMapData.fromRoute(route).progressAt(const LatLng(13.0, 80.0)),
      0,
    );
  });
}
