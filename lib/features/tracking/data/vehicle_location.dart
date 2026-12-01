import '../../../core/errors/api_exception.dart';

enum VehicleLocationStatus { online, offline }

class VehicleLocation {
  const VehicleLocation({
    required this.vehicleId,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.timestamp,
    required this.status,
  });

  static final _timezoneSuffix =
      RegExp(r'(?:Z|[+-]\d{2}:\d{2})$', caseSensitive: false);

  final String vehicleId;
  final double? latitude;
  final double? longitude;
  final double? speed;
  final DateTime? timestamp;
  final VehicleLocationStatus status;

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

    return VehicleLocation(
      vehicleId: rawVehicleId.trim(),
      latitude: latitude,
      longitude: longitude,
      speed: speed,
      timestamp: _readTimestamp(json['timestamp']),
      status: status,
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
