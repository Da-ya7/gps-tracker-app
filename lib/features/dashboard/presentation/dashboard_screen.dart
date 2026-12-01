import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../../auth/data/current_user.dart';
import '../../vehicle/data/assigned_vehicle.dart';
import '../application/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final vehicleState = ref.watch(assignedVehicleProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vehicle dashboard'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Your account',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _UserCard(user: authState.currentUser),
                const SizedBox(height: 28),
                Text(
                  'Assigned vehicle',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: vehicleState.when(
                      loading: () => const _VehicleLoading(),
                      error: (error, stackTrace) => _VehicleError(
                        message: error is ApiException
                            ? error.message
                            : 'Could not load vehicle information. '
                                'Please try again.',
                        onRetry: () =>
                            ref.invalidate(assignedVehicleProvider),
                      ),
                      data: (vehicle) => vehicle == null
                          ? const _NoVehicle()
                          : _VehicleDetails(vehicle: vehicle),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: () => context.push('/route-details'),
                  icon: const Icon(Icons.alt_route),
                  label: const Text('View assigned route'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.push('/gps-history'),
                  icon: const Icon(Icons.history),
                  label: const Text('View GPS history'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: authState.status == AuthStatus.loggingOut
                      ? null
                      : () => unawaited(
                            ref
                                .read(authControllerProvider.notifier)
                                .logout(),
                          ),
                  icon: authState.status == AuthStatus.loggingOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout),
                  label: Text(
                    authState.status == AuthStatus.loggingOut
                        ? 'Logging out'
                        : 'Log out',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'GPS Vehicle Tracker',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});

  final CurrentUser? user;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: colors.primaryContainer,
              foregroundColor: colors.onPrimaryContainer,
              child: const Icon(Icons.person_outline),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.name ?? 'Signed-in user',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (user != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      user!.email,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleLoading extends StatelessWidget {
  const _VehicleLoading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading assigned vehicle',
      child: const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}

class _VehicleError extends StatelessWidget {
  const _VehicleError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    );
  }
}

class _NoVehicle extends StatelessWidget {
  const _NoVehicle();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          Icon(Icons.directions_car_outlined),
          SizedBox(width: 14),
          Expanded(
            child: Text('No vehicle is currently assigned to your account.'),
          ),
        ],
      ),
    );
  }
}

class _VehicleDetails extends StatelessWidget {
  const _VehicleDetails({required this.vehicle});

  final AssignedVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.directions_car_filled_outlined,
          size: 36,
          color: colors.primary,
        ),
        const SizedBox(height: 16),
        Text(
          vehicle.plate,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Registration number',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
        const Divider(height: 28),
        Text('Vehicle code', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text(vehicle.code, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
