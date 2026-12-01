import 'package:latlong2/latlong.dart';

import '../data/gps_history_record.dart';

class GpsHistoryMapPoint {
  const GpsHistoryMapPoint({
    required this.sequence,
    required this.record,
    required this.location,
  });

  final int sequence;
  final GpsHistoryRecord record;
  final LatLng location;
}

class GpsHistoryMapData {
  GpsHistoryMapData._(this.points);

  final List<GpsHistoryMapPoint> points;

  factory GpsHistoryMapData.fromRecords(List<GpsHistoryRecord> records) {
    final points = <GpsHistoryMapPoint>[];
    for (var index = 0; index < records.length; index++) {
      final record = records[index];
      if (!record.latitude.isFinite ||
          !record.longitude.isFinite ||
          record.latitude < -90 ||
          record.latitude > 90 ||
          record.longitude < -180 ||
          record.longitude > 180) {
        continue;
      }

      final location = LatLng(record.latitude, record.longitude);
      if (!location.isValid) continue;
      points.add(
        GpsHistoryMapPoint(
          sequence: points.length + 1,
          record: record,
          location: location,
        ),
      );
    }

    return GpsHistoryMapData._(List.unmodifiable(points));
  }

  List<LatLng> get polylinePoints => points.length < 2
      ? const []
      : List.unmodifiable(points.map((point) => point.location));
}
