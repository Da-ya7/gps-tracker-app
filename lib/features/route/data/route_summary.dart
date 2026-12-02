import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../vehicle/data/assigned_vehicle.dart';
import 'assigned_route.dart';

@immutable
class RouteSummary {
  const RouteSummary({
    required this.id,
    required this.name,
    this.description,
    required this.startName,
    required this.endName,
    required this.pointCount,
    required this.vehicleCount,
  });

  final int id;
  final String name;
  final String? description;
  final String startName;
  final String endName;
  final int pointCount;
  final int vehicleCount;

  factory RouteSummary.fromJson(Object? json) {
    if (json is! Map) {
      throw ApiException.unexpectedResponse();
    }

    final id = _readInt(json['id']);
    if (id == null || id <= 0) {
      throw ApiException.unexpectedResponse();
    }

    final rawName = _readText(json['name']);
    final name = rawName ?? 'Route $id';
    final description = _readText(json['description']);
    final startName = _readText(json['start_name']) ?? '';
    final endName = _readText(json['end_name']) ?? '';
    final pointCount = (_readInt(json['point_count']) ?? 0).clamp(0, 1 << 30);
    final vehicleCount =
        (_readInt(json['vehicle_count']) ?? 0).clamp(0, 1 << 30);

    return RouteSummary(
      id: id,
      name: name,
      description: description,
      startName: startName,
      endName: endName,
      pointCount: pointCount,
      vehicleCount: vehicleCount,
    );
  }

  static int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num && value.isFinite) return value.toInt();
    return null;
  }

  static String? _readText(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RouteSummary &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          description == other.description &&
          startName == other.startName &&
          endName == other.endName &&
          pointCount == other.pointCount &&
          vehicleCount == other.vehicleCount;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        description,
        startName,
        endName,
        pointCount,
        vehicleCount,
      );
}

@immutable
class RouteSelectionResult {
  const RouteSelectionResult({
    this.route,
    this.vehicle,
  });

  final AssignedRoute? route;
  final AssignedVehicle? vehicle;

  factory RouteSelectionResult.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final rawRoute = json['route'];
    final rawVehicle = json['vehicle'];

    return RouteSelectionResult(
      route: rawRoute is Map<String, dynamic>
          ? AssignedRoute.fromJson(rawRoute)
          : null,
      vehicle: rawVehicle is Map<String, dynamic>
          ? AssignedVehicle.fromJson(rawVehicle)
          : null,
    );
  }
}
