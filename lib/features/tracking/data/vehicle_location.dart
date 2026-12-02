import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';

enum VehicleLocationStatus { online, offline }

@immutable
class RouteProgress {
  const RouteProgress({
    this.percent,
    this.distanceTotalKm,
    this.distanceTravelledKm,
    this.distanceRemainingKm,
    this.avgSpeedKmh,
    this.etaSeconds,
    this.etaAt,
    this.offRoute,
    this.distanceFromRouteM,
    this.arrived,
  });

  final double? percent;
  final double? distanceTotalKm;
  final double? distanceTravelledKm;
  final double? distanceRemainingKm;
  final double? avgSpeedKmh;
  final int? etaSeconds;
  final DateTime? etaAt;
  final bool? offRoute;
  final double? distanceFromRouteM;
  final bool? arrived;

  factory RouteProgress.fromJson(Object? json) {
    if (json is! Map) {
      return const RouteProgress();
    }

    return RouteProgress(
      percent: _tryDouble(json['percent']),
      distanceTotalKm: _tryDouble(json['distance_total_km']),
      distanceTravelledKm: _tryDouble(json['distance_travelled_km']),
      distanceRemainingKm: _tryDouble(json['distance_remaining_km']),
      avgSpeedKmh: _tryDouble(json['avg_speed_kmh']),
      etaSeconds: _tryInt(json['eta_seconds']),
      etaAt: _tryDateTime(json['eta_at']),
      offRoute: _tryBool(json['off_route']),
      distanceFromRouteM: _tryDouble(json['distance_from_route_m']),
      arrived: _tryBool(json['arrived']),
    );
  }

  static double? _tryDouble(Object? value) {
    if (value is num && value.isFinite) {
      return value.toDouble();
    }
    return null;
  }

  static int? _tryInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is double && value.isFinite) {
      return value.round();
    }
    return null;
  }

  static DateTime? _tryDateTime(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return DateTime.tryParse(trimmed)?.toUtc();
  }

  static bool? _tryBool(Object? value) {
    if (value is bool) return value;
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RouteProgress &&
          runtimeType == other.runtimeType &&
          percent == other.percent &&
          distanceTotalKm == other.distanceTotalKm &&
          distanceTravelledKm == other.distanceTravelledKm &&
          distanceRemainingKm == other.distanceRemainingKm &&
          avgSpeedKmh == other.avgSpeedKmh &&
          etaSeconds == other.etaSeconds &&
          etaAt == other.etaAt &&
          offRoute == other.offRoute &&
          distanceFromRouteM == other.distanceFromRouteM &&
          arrived == other.arrived;

  @override
  int get hashCode => Object.hash(
        percent,
        distanceTotalKm,
        distanceTravelledKm,
        distanceRemainingKm,
        avgSpeedKmh,
        etaSeconds,
        etaAt,
        offRoute,
        distanceFromRouteM,
        arrived,
      );
}

class VehicleLocation {
  const VehicleLocation({
    required this.vehicleId,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.timestamp,
    required this.status,
    this.routeProgress,
  });

  static final _timezoneSuffix =
      RegExp(r'(?:Z|[+-]\d{2}:\d{2})$', caseSensitive: false);

  final String vehicleId;
  final double? latitude;
  final double? longitude;
  final double? speed;
  final DateTime? timestamp;
  final VehicleLocationStatus status;
  final RouteProgress? routeProgress;

  bool get hasCoordinates => latitude != null && longitude != null;

  factory VehicleLocation.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final rawVehicleId = json['vehicle_id'];
    final rawStatus = json['status'];
    if (rawVehicleId is! String || rawVehicleId.trim().isEmpty) {
      throw ApiException.unexpectedResponse();
    }

    final status = switch (rawStatus) {
      'online' => VehicleLocationStatus.online,
      'offline' => VehicleLocationStatus.offline,
      _ => throw ApiException.unexpectedResponse(),
    };

    final latitude = _readOptionalNumber(json['latitude']);
    final longitude = _readOptionalNumber(json['longitude']);
    if ((latitude == null) != (longitude == null)) {
      throw ApiException.unexpectedResponse();
    }
    if (latitude != null &&
        (latitude < -90 ||
            latitude > 90 ||
            longitude! < -180 ||
            longitude > 180)) {
      throw ApiException.unexpectedResponse();
    }

    final speed = _readOptionalNumber(json['speed']);
    if (speed != null && speed < 0) {
      throw ApiException.unexpectedResponse();
    }

    final rawProgress = json['route_progress'];

    return VehicleLocation(
      vehicleId: rawVehicleId.trim(),
      latitude: latitude,
      longitude: longitude,
      speed: speed,
      timestamp: _readTimestamp(json['timestamp']),
      status: status,
      routeProgress:
          rawProgress is Map ? RouteProgress.fromJson(rawProgress) : null,
    );
  }

  static double? _readOptionalNumber(Object? value) {
    if (value == null) return null;
    if (value is! num || !value.isFinite) {
      throw ApiException.unexpectedResponse();
    }
    return value.toDouble();
  }

  static DateTime? _readTimestamp(Object? value) {
    if (value == null) return null;
    if (value is! String || !_timezoneSuffix.hasMatch(value)) {
      throw ApiException.unexpectedResponse();
    }

    try {
      return DateTime.parse(value).toUtc();
    } on FormatException {
      throw ApiException.unexpectedResponse();
    }
  }
}
