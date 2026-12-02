import 'dart:math' as math;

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

  double progressAt(LatLng location) {
    if (points.length < 2 || !location.isValid) return 0;

    const distance = Distance();
    final segmentLengths = <double>[];
    var totalLength = 0.0;
    for (var index = 0; index < points.length - 1; index++) {
      final length = distance.as(
        LengthUnit.Meter,
        points[index].location,
        points[index + 1].location,
      );
      segmentLengths.add(length);
      totalLength += length;
    }
    if (totalLength == 0) return 0;

    var traversedLength = 0.0;
    var closestDistance = double.infinity;
    var progress = 0.0;
    for (var index = 0; index < points.length - 1; index++) {
      final start = points[index].location;
      final end = points[index + 1].location;
      final referenceLatitude =
          (location.latitude + start.latitude + end.latitude) * math.pi / 540;
      final startX = start.longitude * math.cos(referenceLatitude);
      final startY = start.latitude;
      final segmentX =
          (end.longitude - start.longitude) * math.cos(referenceLatitude);
      final segmentY = end.latitude - start.latitude;
      final locationX = location.longitude * math.cos(referenceLatitude);
      final locationY = location.latitude;
      final segmentLengthSquared = segmentX * segmentX + segmentY * segmentY;
      final fraction = segmentLengthSquared == 0
          ? 0.0
          : (((locationX - startX) * segmentX +
                      (locationY - startY) * segmentY) /
                  segmentLengthSquared)
              .clamp(0.0, 1.0)
              .toDouble();
      final projectedLocation = LatLng(
        start.latitude + (end.latitude - start.latitude) * fraction,
        start.longitude + (end.longitude - start.longitude) * fraction,
      );
      final distanceFromRoute = distance.as(
        LengthUnit.Meter,
        location,
        projectedLocation,
      );

      if (distanceFromRoute < closestDistance) {
        closestDistance = distanceFromRoute;
        progress =
            (traversedLength + segmentLengths[index] * fraction) / totalLength;
      }
      traversedLength += segmentLengths[index];
    }

    return progress.clamp(0.0, 1.0).toDouble();
  }
}
