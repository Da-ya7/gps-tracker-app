import 'package:latlong2/latlong.dart';

import '../data/assigned_route.dart';

enum RouteMapPointKind { start, stop, destination }

class RouteMapPoint {
  const RouteMapPoint({
    required this.sequence,
    required this.location,
    required this.kind,
  });

  final int sequence;
  final LatLng location;
  final RouteMapPointKind kind;

  String get label => switch (kind) {
        RouteMapPointKind.start => 'Start',
        RouteMapPointKind.stop => 'Stop $sequence',
        RouteMapPointKind.destination => 'Destination',
      };
}

class RouteMapData {
  const RouteMapData._(this.points);

  final List<RouteMapPoint> points;

  factory RouteMapData.fromRoute(AssignedRoute route) {
    final validPoints = <(int, LatLng)>[];
    for (final point in route.points) {
      if (!point.lat.isFinite || !point.lng.isFinite) continue;

      final location = LatLng(point.lat, point.lng);
      if (location.isValid) {
        validPoints.add((point.seq, location));
      }
    }

    final mapPoints = <RouteMapPoint>[];
    for (var index = 0; index < validPoints.length; index++) {
      final kind = index == 0
          ? RouteMapPointKind.start
          : index == validPoints.length - 1
              ? RouteMapPointKind.destination
              : RouteMapPointKind.stop;
      final (sequence, location) = validPoints[index];
      mapPoints.add(
        RouteMapPoint(
          sequence: sequence,
          location: location,
          kind: kind,
        ),
      );
    }

    return RouteMapData._(List.unmodifiable(mapPoints));
  }

  List<LatLng> get polylinePoints => points.length < 2
      ? const []
      : List.unmodifiable(points.map((point) => point.location));
}
