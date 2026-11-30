import '../../../core/errors/api_exception.dart';

class AssignedRoute {
  const AssignedRoute({
    required this.id,
    required this.name,
    required this.description,
    required this.startName,
    required this.endName,
    required this.points,
  });

  final int id;
  final String name;
  final String? description;
  final String startName;
  final String endName;
  final List<AssignedRoutePoint> points;

  factory AssignedRoute.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final id = json['id'];
    final name = json['name'];
    final description = json['description'];
    final startName = json['start_name'];
    final endName = json['end_name'];
    final rawPoints = json['points'];
    final parsedDescription =
        description is String ? description : null;
    if (id is! int ||
        id <= 0 ||
        name is! String ||
        (description != null && description is! String) ||
        startName is! String ||
        endName is! String ||
        rawPoints is! List) {
      throw ApiException.unexpectedResponse();
    }

    final points = <AssignedRoutePoint>[];
    for (final point in rawPoints) {
      points.add(AssignedRoutePoint.fromJson(point));
    }

    return AssignedRoute(
      id: id,
      name: name,
      description: parsedDescription,
      startName: startName,
      endName: endName,
      points: List.unmodifiable(points),
    );
  }
}

class AssignedRoutePoint {
  const AssignedRoutePoint({
    required this.seq,
    required this.lat,
    required this.lng,
  });

  final int seq;
  final double lat;
  final double lng;

  factory AssignedRoutePoint.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final seq = json['seq'];
    final latitude = json['lat'];
    final longitude = json['lng'];
    if (seq is! int || latitude is! num || longitude is! num) {
      throw ApiException.unexpectedResponse();
    }

    return AssignedRoutePoint(
      seq: seq,
      lat: latitude.toDouble(),
      lng: longitude.toDouble(),
    );
  }
}
