import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/application/auth_controller.dart';
import '../../vehicle/data/assigned_vehicle.dart';
import '../../vehicle/data/vehicle_repository.dart';

final vehicleRepositoryProvider = Provider<VehicleRepository>(
  (ref) => ApiVehicleRepository(ref.watch(apiClientProvider).dio),
);

final assignedVehicleProvider =
    FutureProvider.autoDispose<AssignedVehicle?>(
  (ref) => ref.watch(vehicleRepositoryProvider).getAssignedVehicle(),
  retry: (_, _) => null,
);
