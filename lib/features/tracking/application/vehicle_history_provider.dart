import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../../auth/application/auth_controller.dart';
import '../data/gps_history_record.dart';
import '../data/history_time_range.dart';
import '../data/vehicle_history_repository.dart';

const int gpsHistoryPageSize = 1000;

final vehicleHistoryRepositoryProvider = Provider<VehicleHistoryRepository>(
  (ref) => ApiVehicleHistoryRepository(ref.watch(apiClientProvider).dio),
);

final vehicleHistoryProvider =
    NotifierProvider.autoDispose<VehicleHistoryController, VehicleHistoryState>(
  VehicleHistoryController.new,
);

class VehicleHistoryState {
  const VehicleHistoryState({
    this.records = const [],
    this.from,
    this.to,
    this.offset = 0,
    this.limit = gpsHistoryPageSize,
    this.isLoading = false,
    this.hasLoaded = false,
    this.hasNextPage = false,
    this.errorMessage,
  });

  final List<GpsHistoryRecord> records;
  final DateTime? from;
  final DateTime? to;
  final int offset;
  final int limit;
  final bool isLoading;
  final bool hasLoaded;
  final bool hasNextPage;
  final String? errorMessage;

  int get pageNumber => offset ~/ limit + 1;
  bool get hasPreviousPage => offset >= limit;

  VehicleHistoryState copyWith({
    List<GpsHistoryRecord>? records,
    DateTime? from,
    DateTime? to,
    int? offset,
    int? limit,
    bool? isLoading,
    bool? hasLoaded,
    bool? hasNextPage,
    String? errorMessage,
    bool clearError = false,
    bool clearRange = false,
  }) {
    return VehicleHistoryState(
      records: records ?? this.records,
      from: clearRange ? null : from ?? this.from,
      to: clearRange ? null : to ?? this.to,
      offset: offset ?? this.offset,
      limit: limit ?? this.limit,
      isLoading: isLoading ?? this.isLoading,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class VehicleHistoryController extends Notifier<VehicleHistoryState> {
  bool _requestInFlight = false;
  bool _disposed = false;
  int _lastRequestedOffset = 0;

  @override
  VehicleHistoryState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const VehicleHistoryState();
  }

  Future<void> loadRange(DateTime from, DateTime to) async {
    final rangeError = validateHistoryTimeRange(from, to);
    if (rangeError != null) {
      state = state.copyWith(
        records: const [],
        offset: 0,
        isLoading: false,
        hasLoaded: false,
        hasNextPage: false,
        errorMessage: rangeError,
        clearRange: true,
      );
      return;
    }
    if (state.isLoading) return;

    final fromUtc = from.toUtc();
    final toUtc = to.toUtc();
    _lastRequestedOffset = 0;
    state = state.copyWith(
      records: const [],
      from: fromUtc,
      to: toUtc,
      offset: 0,
      isLoading: true,
      hasLoaded: false,
      hasNextPage: false,
      clearError: true,
    );
    await _fetchPage(offset: 0);
  }

  Future<void> loadNextPage() async {
    if (state.isLoading || !state.hasNextPage || state.from == null) return;
    await _fetchPage(offset: state.offset + state.limit);
  }

  Future<void> loadPreviousPage() async {
    if (state.isLoading || !state.hasPreviousPage || state.from == null) return;
    await _fetchPage(offset: state.offset - state.limit);
  }

  Future<void> retry() async {
    if (state.isLoading || state.from == null || state.to == null) return;
    await _fetchPage(offset: _lastRequestedOffset);
  }

  Future<void> _fetchPage({required int offset}) async {
    if (_requestInFlight || state.from == null || state.to == null) return;
    _requestInFlight = true;
    _lastRequestedOffset = offset;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final page = await ref.read(vehicleHistoryRepositoryProvider).getHistory(
            from: state.from!,
            to: state.to!,
            limit: gpsHistoryPageSize,
            offset: offset,
          );
      if (_disposed) return;
      state = state.copyWith(
        records: page.items,
        offset: page.offset,
        limit: page.limit,
        isLoading: false,
        hasLoaded: true,
        hasNextPage: page.items.length == page.limit,
        clearError: true,
      );
    } on ApiException catch (exception) {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: exception.message,
      );
    } on TokenStorageException {
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: 'Secure session storage is unavailable.',
      );
    } finally {
      _requestInFlight = false;
    }
  }
}
