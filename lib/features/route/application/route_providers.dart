import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../tracking/application/vehicle_tracking_provider.dart';
import '../data/assigned_route.dart';
import '../data/route_repository.dart';
import '../data/route_summary.dart';

final routeRepositoryProvider = Provider<RouteRepository>(
  (ref) => ApiRouteRepository(ref.watch(apiClientProvider).dio),
);

final assignedRouteProvider = FutureProvider.autoDispose<AssignedRoute?>(
  (ref) => ref.watch(routeRepositoryProvider).getAssignedRoute(),
  retry: (retryCount, error) => null,
);

final availableRoutesProvider = FutureProvider.autoDispose<List<RouteSummary>>(
  (ref) => ref.watch(routeRepositoryProvider).listRoutes(),
  retry: (retryCount, error) => null,
);

final assignmentStatusProvider =
    AsyncNotifierProvider<AssignmentStatusController, bool>(
  AssignmentStatusController.new,
  retry: (retryCount, error) => null,
);

class AssignmentStatusController extends AsyncNotifier<bool> {
  @override
  FutureOr<bool> build() async {
    final authState = ref.watch(authControllerProvider);
    if (!authState.isAuthenticated) {
      return false;
    }

    final route = await ref.read(routeRepositoryProvider).getAssignedRoute();
    return route != null;
  }

  void markAssigned() {
    state = const AsyncData(true);
    ref.invalidate(assignedRouteProvider);
    ref.invalidate(assignedVehicleProvider);
    ref.invalidate(vehicleTrackingProvider);
  }

  void retry() {
    ref.invalidateSelf();
  }
}
