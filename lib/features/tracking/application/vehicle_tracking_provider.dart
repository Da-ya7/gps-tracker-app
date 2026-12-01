import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../../auth/application/auth_controller.dart';
import '../data/vehicle_location.dart';
import '../data/vehicle_location_repository.dart';

final vehicleLocationRepositoryProvider = Provider<VehicleLocationRepository>(
  (ref) => ApiVehicleLocationRepository(ref.watch(apiClientProvider).dio),
);

final vehicleLocationPollingIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 5),
);

final vehicleTrackingProvider = NotifierProvider.autoDispose<
    VehicleTrackingController, VehicleTrackingState>(
  VehicleTrackingController.new,
);

class VehicleTrackingState {
  const VehicleTrackingState({
    this.isTracking = false,
    this.isLoading = false,
    this.location,
    this.lastSuccessfulUpdateAt,
    this.errorMessage,
  });

  final bool isTracking;
  final bool isLoading;
  final VehicleLocation? location;
  final DateTime? lastSuccessfulUpdateAt;
  final String? errorMessage;

  VehicleTrackingState copyWith({
    bool? isTracking,
    bool? isLoading,
    VehicleLocation? location,
    DateTime? lastSuccessfulUpdateAt,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VehicleTrackingState(
      isTracking: isTracking ?? this.isTracking,
      isLoading: isLoading ?? this.isLoading,
      location: location ?? this.location,
      lastSuccessfulUpdateAt:
          lastSuccessfulUpdateAt ?? this.lastSuccessfulUpdateAt,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class VehicleTrackingController extends Notifier<VehicleTrackingState> {
  Timer? _timer;
  AppLifecycleListener? _lifecycleListener;
  Duration _pollInterval = const Duration(seconds: 5);
  bool _isAuthenticated = false;
  bool _isForeground = true;
  bool _requestInFlight = false;
  bool _disposed = false;
  int _requestGeneration = 0;

  @override
  VehicleTrackingState build() {
    _disposed = false;
    _isAuthenticated = ref.read(authControllerProvider).isAuthenticated;
    _pollInterval = ref.read(vehicleLocationPollingIntervalProvider);
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    _isForeground =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    _lifecycleListener =
        AppLifecycleListener(onStateChange: _handleLifecycleChange);

    ref.listen(authControllerProvider, (previous, next) {
      _isAuthenticated = next.isAuthenticated;
      if (!_isAuthenticated) {
        stopTracking();
        return;
      }

      if (!state.isTracking) {
        state = state.copyWith(
          isTracking: true,
          isLoading: state.location == null,
          clearError: true,
        );
      }
      _startPolling();
    });

    ref.onDispose(() {
      _disposed = true;
      _requestGeneration++;
      _cancelTimer();
      _lifecycleListener?.dispose();
      _lifecycleListener = null;
    });

    final initialState = VehicleTrackingState(
      isTracking: _isAuthenticated,
      isLoading: _isAuthenticated,
    );
    if (_isAuthenticated && _isForeground) {
      scheduleMicrotask(_startPolling);
    }
    return initialState;
  }

  void startTracking() {
    if (_disposed || !_isAuthenticated) return;
    state = state.copyWith(
      isTracking: true,
      isLoading: state.location == null,
      clearError: true,
    );
    _startPolling();
  }

  void stopTracking() {
    if (_disposed) return;
    _requestGeneration++;
    _cancelTimer();
    state = state.copyWith(isTracking: false, isLoading: false);
  }

  void retry() {
    if (!state.isTracking) return;
    unawaited(_poll());
  }

  void _handleLifecycleChange(AppLifecycleState lifecycleState) {
    _isForeground = lifecycleState == AppLifecycleState.resumed;
    if (_isForeground) {
      _startPolling();
    } else {
      _cancelTimer();
    }
  }

  void _startPolling() {
    if (_disposed ||
        !_isAuthenticated ||
        !_isForeground ||
        !state.isTracking ||
        _timer != null) {
      return;
    }

    unawaited(_poll());
    _timer = Timer.periodic(_pollInterval, (_) => unawaited(_poll()));
  }

  Future<void> _poll() async {
    if (_disposed ||
        !_isAuthenticated ||
        !_isForeground ||
        !state.isTracking ||
        _requestInFlight) {
      return;
    }

    _requestInFlight = true;
    final generation = _requestGeneration;
    state = state.copyWith(isLoading: state.location == null);

    try {
      final location = await ref
          .read(vehicleLocationRepositoryProvider)
          .getCurrentLocation();
      if (!_canApplyResult(generation)) return;
      state = state.copyWith(
        location: location,
        lastSuccessfulUpdateAt: DateTime.now().toUtc(),
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (exception) {
      if (_canApplyResult(generation)) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: exception.message,
        );
      }
    } on TokenStorageException {
      if (_canApplyResult(generation)) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Secure session storage is unavailable.',
        );
      }
    } finally {
      _requestInFlight = false;
    }
  }

  bool _canApplyResult(int generation) =>
      !_disposed &&
      generation == _requestGeneration &&
      _isAuthenticated &&
      state.isTracking;

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }
}
