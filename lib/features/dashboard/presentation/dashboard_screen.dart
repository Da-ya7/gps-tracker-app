import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/trackline_components.dart';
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
    final textTheme = Theme.of(context).textTheme;
    final user = authState.currentUser;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: TrackLineAppBar(
        title: 'Vehicle dashboard',
        showBrandMark: true,
        trailing: _UserAvatarBadge(user: user),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              children: [
                Row(
                  children: [
                    Text('Assigned vehicle', style: textTheme.titleLarge),
                    const Spacer(),
                    vehicleState.when(
                      loading: () => const TrackLineStatusPill(
                        label: 'Syncing',
                        tone: TrackLineTone.neutral,
                      ),
                      error: (_, __) => const TrackLineStatusPill(
                        label: 'Unavailable',
                        tone: TrackLineTone.error,
                      ),
                      data: (vehicle) => TrackLineStatusPill(
                        label: vehicle == null ? 'Unassigned' : 'Online',
                        tone: vehicle == null
                            ? TrackLineTone.neutral
                            : TrackLineTone.live,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TrackLineCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.all(18),
                  child: vehicleState.when(
                    loading: () => const _VehicleLoading(),
                    error: (error, stackTrace) => _VehicleError(
                      message: error is ApiException
                          ? error.message
                          : 'Could not load vehicle information. '
                              'Please try again.',
                      onRetry: () => ref.invalidate(assignedVehicleProvider),
                    ),
                    data: (vehicle) => vehicle == null
                        ? const _NoVehicle()
                        : _VehicleDetails(vehicle: vehicle),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () => context.push('/route-details'),
                    icon: const Icon(Icons.alt_route_rounded, size: 20),
                    label: const Text('View assigned route'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/gps-history'),
                    icon: const Icon(
                      Icons.history_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    label: const Text('View GPS history'),
                  ),
                ),
                const SizedBox(height: 26),
                Text('Your account', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                _UserCard(
                  user: user,
                  isLoggingOut: authState.status == AuthStatus.loggingOut,
                  onLogout: () => unawaited(
                    ref.read(authControllerProvider.notifier).logout(),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'GPS Vehicle Tracker',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UserAvatarBadge extends StatelessWidget {
  const _UserAvatarBadge({required this.user});

  final CurrentUser? user;

  @override
  Widget build(BuildContext context) {
    final initial = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()[0].toUpperCase()
        : null;
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: initial != null
          ? Text(
              initial,
              style: const TextStyle(
                color: AppColors.onPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            )
          : const Icon(
              Icons.person_outline_rounded,
              color: AppColors.onPrimary,
              size: 18,
            ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.isLoggingOut,
    required this.onLogout,
  });

  final CurrentUser? user;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return TrackLineCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrackLineInsetPanel(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.liveTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surfaceContainerLow,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Signed-in user',
                        style: textTheme.titleMedium,
                      ),
                      if (user != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          user!.email,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isLoggingOut ? null : onLogout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.onSurface,
              backgroundColor: AppColors.surfaceContainerLowest,
            ),
            icon: isLoggingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: AppColors.error,
                  ),
            label: Text(isLoggingOut ? 'Logging out' : 'Log out'),
          ),
        ],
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
    return TrackLineErrorBanner(
      message: message,
      onRetry: onRetry,
    );
  }
}

class _NoVehicle extends StatelessWidget {
  const _NoVehicle();

  @override
  Widget build(BuildContext context) {
    return TrackLineInsetPanel(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.directions_car_outlined,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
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
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.liveTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                size: 24,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle.plate,
                    style: AppTheme.telemetryStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Registration number',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TrackLineInsetPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VEHICLE CODE',
                      style: textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vehicle.code,
                      style: AppTheme.telemetryStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.border,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ASSIGNMENT',
                      style: textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Active unit',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
