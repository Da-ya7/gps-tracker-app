import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/route/data/assigned_route.dart';

void main() {
  test('parses route fields and preserves backend point order', () {
    final route = AssignedRoute.fromJson({
      'id': 12,
      'name': 'North Loop',
      'description': null,
      'start_name': 'Depot',
      'end_name': 'Terminal',
      'points': [
        {'seq': 3, 'lat': 13.0827, 'lng': 80.2707},
        {'seq': 1, 'lat': 13.01, 'lng': 80.21},
      ],
    });

    expect(route.id, 12);
    expect(route.name, 'North Loop');
    expect(route.description, isNull);
    expect(route.startName, 'Depot');
    expect(route.endName, 'Terminal');
    expect(route.points.map((point) => point.seq), [3, 1]);
    expect(route.points.first.lat, 13.0827);
    expect(route.points.first.lng, 80.2707);
  });

  test('accepts a missing nullable description', () {
    final route = AssignedRoute.fromJson({
      'id': 12,
      'name': 'North Loop',
      'start_name': 'Depot',
      'end_name': 'Terminal',
      'points': <Object?>[],
    });

    expect(route.description, isNull);
    expect(route.points, isEmpty);
  });

  test('rejects malformed route and point fields', () {
    expect(
      () => AssignedRoute.fromJson({
        'id': 12,
        'name': 'North Loop',
        'description': null,
        'start_name': 'Depot',
        'end_name': 'Terminal',
        'points': [
          {'seq': 'first', 'lat': 13.0, 'lng': 80.0},
        ],
      }),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.unexpectedResponse,
        ),
      ),
    );
  });

  test('rejects null route coordinates instead of treating them as valid', () {
    expect(
      () => AssignedRoute.fromJson({
        'id': 12,
        'name': 'North Loop',
        'description': null,
        'start_name': 'Depot',
        'end_name': 'Terminal',
        'points': [
          {'seq': 1, 'lat': null, 'lng': 80.0},
        ],
      }),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.unexpectedResponse,
        ),
      ),
    );
  });
}
