import '../../../core/errors/api_exception.dart';

class GpsHistoryRecord {
  const GpsHistoryRecord({
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double speed;
  final DateTime timestamp;

  factory GpsHistoryRecord.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final latitude = _readRequiredNumber(json['latitude']);
    final longitude = _readRequiredNumber(json['longitude']);
    final speed = _readRequiredNumber(json['speed']);
    final timestamp = _readTimestamp(json['timestamp']);

    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        speed < 0) {
      throw ApiException.unexpectedResponse();
    }

    return GpsHistoryRecord(
      latitude: latitude,
      longitude: longitude,
      speed: speed,
      timestamp: timestamp,
    );
  }

  static double _readRequiredNumber(Object? value) {
    if (value is! num || !value.isFinite) {
      throw ApiException.unexpectedResponse();
    }
    return value.toDouble();
  }

  static DateTime _readTimestamp(Object? value) {
    if (value is! String ||
        !RegExp(r'(?:Z|[+-]\d{2}:\d{2})$', caseSensitive: false)
            .hasMatch(value)) {
      throw ApiException.unexpectedResponse();
    }

    try {
      return DateTime.parse(value).toUtc();
    } on FormatException {
      throw ApiException.unexpectedResponse();
    }
  }
}

class GpsHistoryPage {
  GpsHistoryPage({
    required List<GpsHistoryRecord> items,
    required this.limit,
    required this.offset,
  }) : items = List.unmodifiable(items);

  final List<GpsHistoryRecord> items;
  final int limit;
  final int offset;

  factory GpsHistoryPage.fromJson(Object? json) {
    if (json is! Map<String, dynamic> ||
        json['items'] is! List<Object?> ||
        json['limit'] is! int ||
        json['offset'] is! int) {
      throw ApiException.unexpectedResponse();
    }

    final rawItems = json['items'] as List<Object?>;
    final limit = json['limit'] as int;
    final offset = json['offset'] as int;
    if (limit < 1 || limit > 1000 || offset < 0 || rawItems.length > limit) {
      throw ApiException.unexpectedResponse();
    }

    return GpsHistoryPage(
      items: rawItems.map(GpsHistoryRecord.fromJson).toList(growable: false),
      limit: limit,
      offset: offset,
    );
  }
}
