import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/tracking/application/gps_history_map_data.dart';
import 'package:gps_tracker_app/features/tracking/application/journey_playback_controller.dart';
import 'package:gps_tracker_app/features/tracking/application/vehicle_history_provider.dart';
import 'package:gps_tracker_app/features/tracking/data/gps_history_record.dart';
import 'package:gps_tracker_app/features/tracking/data/history_time_range.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_history_repository.dart';

import '../../helpers/auth_test_harness.dart';

void main() {
  group('GPS history parsing', () {
    test('keeps chronological records and normalizes timestamps to UTC', () {
      final page = GpsHistoryPage.fromJson({
        'items': [
          _historyItem(
            latitude: 13.08,
            timestamp: '2026-03-01T04:30:00Z',
          ),
          _historyItem(
            latitude: 13.09,
            timestamp: '2026-03-01T10:01:00+05:30',
          ),
        ],
        'limit': 1000,
        'offset': 0,
      });

      expect(page.items, hasLength(2));
      expect(page.items.first.latitude, 13.08);
      expect(
        page.items.first.timestamp,
        DateTime.utc(2026, 3, 1, 4, 30),
      );
      expect(
        page.items.last.timestamp,
        DateTime.utc(2026, 3, 1, 4, 31),
      );
      expect(page.limit, 1000);
      expect(page.offset, 0);
    });

    test('rejects invalid coordinates, missing fields, and naive timestamps',
        () {
      for (final item in [
        _historyItem(latitude: 91),
        _historyItem(longitude: 181),
        _historyItem(speed: -1),
        _historyItem(timestamp: '2026-03-01T10:00:00'),
        {'latitude': 13.0},
      ]) {
        expect(
          () => GpsHistoryRecord.fromJson(item),
          throwsA(isA<ApiException>()),
        );
      }
    });

    test('rejects malformed or oversized pages', () {
      expect(
        () => GpsHistoryPage.fromJson({
          'items': [_historyItem()],
          'limit': 1001,
          'offset': 0,
        }),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => GpsHistoryPage.fromJson({
          'items': 'not-a-list',
          'limit': 100,
          'offset': 0,
        }),
        throwsA(isA<ApiException>()),
      );
    });
  });

  test('validates ordering while allowing API-supported future ranges', () {
    final now = DateTime.utc(2026, 3, 1, 12);

    expect(
      validateHistoryTimeRange(
        now.subtract(const Duration(minutes: 5)),
        now,
      ),
      isNull,
    );
    expect(validateHistoryTimeRange(now, now), isNull);
    expect(
      validateHistoryTimeRange(now, now.subtract(const Duration(minutes: 1))),
      contains('earlier'),
    );
    expect(
      validateHistoryTimeRange(now, now.add(const Duration(minutes: 1))),
      isNull,
    );
  });

  test('history request uses authenticated endpoint and exact query names',
      () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'history-jwt'),
      responseHandler: (options) {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/me/vehicle/history');
        expect(options.headers['Authorization'], 'Bearer history-jwt');
        expect(options.queryParameters, {
          'from': '2026-03-01T04:00:00.000Z',
          'to': '2026-03-01T05:00:00.000Z',
          'limit': 1000,
          'offset': 25,
        });
        return _jsonResponse({
          'items': [_historyItem()],
          'limit': 1000,
          'offset': 25,
        });
      },
    );
    addTearDown(harness.dispose);

    final page = await harness.container
        .read(vehicleHistoryRepositoryProvider)
        .getHistory(
          from: DateTime.utc(2026, 3, 1, 4),
          to: DateTime.utc(2026, 3, 1, 5),
          limit: 1000,
          offset: 25,
        );

    expect(page.items, hasLength(1));
    expect(page.offset, 25);
  });

  test('maps backend range validation errors to a history-specific message',
      () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'history-jwt'),
      responseHandler: (_) => _jsonResponse(
        {'detail': "'from' must be earlier than or equal to 'to'"},
        statusCode: 422,
      ),
    );
    addTearDown(harness.dispose);

    await expectLater(
      harness.container.read(vehicleHistoryRepositoryProvider).getHistory(
            from: DateTime.utc(2026, 3, 1, 5),
            to: DateTime.utc(2026, 3, 1, 4),
            limit: 1000,
            offset: 0,
          ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'The server rejected the selected history time range.',
        ),
      ),
    );
  });

  test('unauthorized history response uses the existing auth flow', () async {
    final storage = MemoryTokenStorage(token: 'history-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (options) {
        if (options.path == '/api/v1/auth/me') {
          return _jsonResponse({
            'id': 42,
            'email': 'driver@example.com',
            'name': 'Test Driver',
            'is_active': true,
            'created_at': '2026-01-02T03:04:05Z',
          });
        }
        return _jsonResponse(
          {'detail': 'Could not validate credentials'},
          statusCode: 401,
        );
      },
    );
    addTearDown(harness.dispose);
    final from = DateTime.utc(2026, 3, 1, 4);
    final to = DateTime.utc(2026, 3, 1, 5);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();
    await expectLater(
      harness.container
          .read(vehicleHistoryRepositoryProvider)
          .getHistory(from: from, to: to, limit: 1000, offset: 0),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.invalidSession,
        ),
      ),
    );

    expect(storage.token, isNull);
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
  });

  test('history provider replaces pages and does not accumulate records',
      () async {
    final requestedOffsets = <int>[];
    final repository = _FakeVehicleHistoryRepository(({
      required from,
      required to,
      required limit,
      required offset,
    }) async {
      requestedOffsets.add(offset);
      final records = offset == 0
          ? List.generate(1000, (index) => _record(index))
          : [_record(1000)];
      return GpsHistoryPage(items: records, limit: limit, offset: offset);
    });
    final container = _historyContainer(repository);
    addTearDown(container.dispose);
    final now = DateTime.now();

    await container
        .read(vehicleHistoryProvider.notifier)
        .loadRange(now.subtract(const Duration(hours: 1)), now);
    expect(container.read(vehicleHistoryProvider).records, hasLength(1000));
    expect(container.read(vehicleHistoryProvider).hasNextPage, isTrue);

    await container.read(vehicleHistoryProvider.notifier).loadNextPage();
    expect(container.read(vehicleHistoryProvider).offset, 1000);
    expect(container.read(vehicleHistoryProvider).records, hasLength(1));
    expect(
      container.read(vehicleHistoryProvider).records.single.latitude,
      _record(1000).latitude,
    );

    await container.read(vehicleHistoryProvider.notifier).loadPreviousPage();
    expect(container.read(vehicleHistoryProvider).offset, 0);
    expect(container.read(vehicleHistoryProvider).records, hasLength(1000));
    expect(requestedOffsets, [0, 1000, 0]);
  });

  test('history provider distinguishes empty results from API errors',
      () async {
    final emptyContainer = _historyContainer(
      _FakeVehicleHistoryRepository(({
        required from,
        required to,
        required limit,
        required offset,
      }) async {
        return GpsHistoryPage(items: [], limit: limit, offset: offset);
      }),
    );
    addTearDown(emptyContainer.dispose);
    final now = DateTime.now();

    await emptyContainer
        .read(vehicleHistoryProvider.notifier)
        .loadRange(now.subtract(const Duration(hours: 1)), now);
    expect(emptyContainer.read(vehicleHistoryProvider).hasLoaded, isTrue);
    expect(emptyContainer.read(vehicleHistoryProvider).records, isEmpty);
    expect(
      emptyContainer.read(vehicleHistoryProvider).errorMessage,
      isNull,
    );

    final errorContainer = _historyContainer(
      _FakeVehicleHistoryRepository(({
        required from,
        required to,
        required limit,
        required offset,
      }) async {
        throw const ApiException(
          kind: ApiFailureKind.connection,
          message: 'Cannot reach the server.',
        );
      }),
    );
    addTearDown(errorContainer.dispose);

    await errorContainer
        .read(vehicleHistoryProvider.notifier)
        .loadRange(now.subtract(const Duration(hours: 1)), now);
    expect(
      errorContainer.read(vehicleHistoryProvider).errorMessage,
      'Cannot reach the server.',
    );
  });

  test('history provider rejects reversed ranges without an API request',
      () async {
    var requestCount = 0;
    final container = _historyContainer(
      _FakeVehicleHistoryRepository(({
        required from,
        required to,
        required limit,
        required offset,
      }) async {
        requestCount++;
        return GpsHistoryPage(items: [], limit: limit, offset: offset);
      }),
    );
    addTearDown(container.dispose);
    final now = DateTime.now();

    await container
        .read(vehicleHistoryProvider.notifier)
        .loadRange(now, now.subtract(const Duration(minutes: 1)));

    expect(requestCount, 0);
    expect(
      container.read(vehicleHistoryProvider).errorMessage,
      contains('earlier'),
    );
  });

  test('history map data preserves backend ordering and filters invalid points',
      () {
    final records = [
      _record(0),
      GpsHistoryRecord(
        latitude: double.nan,
        longitude: 80,
        speed: 0,
        timestamp: DateTime.utc(2026, 3, 1),
      ),
      _record(2),
    ];
    final mapData = GpsHistoryMapData.fromRecords(records);

    expect(mapData.points, hasLength(2));
    expect(mapData.points.first.location.latitude, 13);
    expect(mapData.points.last.location.latitude, 13.000002);
    expect(mapData.polylinePoints, hasLength(2));
    expect(
        GpsHistoryMapData.fromRecords([records.first]).polylinePoints, isEmpty);
  });

  group('JourneyPlaybackController', () {
    testWidgets('repeated play does not create multiple playback timers',
        (tester) async {
      final playback = JourneyPlaybackController(
        pointCount: 3,
        baseInterval: const Duration(milliseconds: 20),
      );
      addTearDown(playback.dispose);

      playback.play();
      playback.play();
      await tester.pump(const Duration(milliseconds: 20));

      expect(playback.currentIndex, 1);
      expect(playback.isPlaying, isTrue);
    });

    testWidgets('plays forward, pauses, resumes, and resets', (tester) async {
      final playback = JourneyPlaybackController(
        pointCount: 3,
        baseInterval: const Duration(milliseconds: 10),
      );
      addTearDown(playback.dispose);

      playback.play();
      expect(playback.isPlaying, isTrue);
      await tester.pump(const Duration(milliseconds: 10));
      expect(playback.currentIndex, 1);

      playback.pause();
      await tester.pump(const Duration(milliseconds: 20));
      expect(playback.currentIndex, 1);
      expect(playback.isPlaying, isFalse);

      playback.play();
      await tester.pump(const Duration(milliseconds: 10));
      expect(playback.currentIndex, 2);
      expect(playback.isPlaying, isFalse);

      playback.reset();
      expect(playback.currentIndex, 0);
    });

    test('supports one record, bounded seeking, and playback speeds', () {
      final onePoint = JourneyPlaybackController(pointCount: 1);
      addTearDown(onePoint.dispose);
      onePoint.play();
      onePoint.seek(20);
      expect(onePoint.isPlaying, isFalse);
      expect(onePoint.currentIndex, 0);

      final playback = JourneyPlaybackController(pointCount: 4);
      addTearDown(playback.dispose);
      playback.setSpeed(4);
      playback.seek(20);
      expect(playback.speed, 4);
      expect(playback.currentIndex, 3);
    });

    test('disposal stops the playback timer', () async {
      final playback = JourneyPlaybackController(
        pointCount: 3,
        baseInterval: const Duration(milliseconds: 10),
      );
      playback.play();
      playback.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(playback.currentIndex, 0);
      expect(playback.isPlaying, isFalse);
    });
  });
}

Map<String, Object?> _historyItem({
  Object? latitude = 13.0827,
  Object? longitude = 80.2707,
  Object? speed = 32.5,
  Object? timestamp = '2026-03-01T10:00:00Z',
}) {
  return {
    'latitude': latitude,
    'longitude': longitude,
    'speed': speed,
    'timestamp': timestamp,
  };
}

GpsHistoryRecord _record(int index) => GpsHistoryRecord(
      latitude: 13 + index / 1000000,
      longitude: 80 + index / 1000000,
      speed: index.toDouble(),
      timestamp: DateTime.utc(2026, 3, 1).add(Duration(seconds: index)),
    );

ResponseBody _jsonResponse(
  Map<String, Object?> body, {
  int statusCode = 200,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    },
  );
}

ProviderContainer _historyContainer(VehicleHistoryRepository repository) {
  final container = ProviderContainer(
    overrides: [
      vehicleHistoryRepositoryProvider.overrideWithValue(repository),
    ],
  );
  container.listen(vehicleHistoryProvider, (_, __) {});
  return container;
}

typedef _HistoryFetch = Future<GpsHistoryPage> Function({
  required DateTime from,
  required DateTime to,
  required int limit,
  required int offset,
});

class _FakeVehicleHistoryRepository implements VehicleHistoryRepository {
  const _FakeVehicleHistoryRepository(this._fetch);

  final _HistoryFetch _fetch;

  @override
  Future<GpsHistoryPage> getHistory({
    required DateTime from,
    required DateTime to,
    required int limit,
    required int offset,
  }) {
    return _fetch(
      from: from,
      to: to,
      limit: limit,
      offset: offset,
    );
  }
}
