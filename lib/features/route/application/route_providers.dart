import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/application/auth_controller.dart';
import '../data/assigned_route.dart';
import '../data/route_repository.dart';

final routeRepositoryProvider = Provider<RouteRepository>(
  (ref) => ApiRouteRepository(ref.watch(apiClientProvider).dio),
);

final assignedRouteProvider = FutureProvider.autoDispose<AssignedRoute?>(
  (ref) => ref.watch(routeRepositoryProvider).getAssignedRoute(),
  retry: (_, _) => null,
);
