import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../../../app/widgets/trackline_components.dart';
import '../../../app/widgets/trackline_shell.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/map/single_world_crs.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../tracking/application/vehicle_tracking_provider.dart';
import '../../tracking/data/vehicle_location.dart';
import '../../vehicle/data/assigned_vehicle.dart';
import '../application/route_map_data.dart';
import '../application/route_providers.dart';
import '../data/assigned_route.dart';

class RouteDetailsScreen extends ConsumerWidget {
  const RouteDetailsScreen({
    super.key,
    this.tileProvider,
  });

  final TileProvider? tileProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final inShell = TrackLineShellScope.of(context);
    final routeState = ref.watch(assignedRouteProvider);
    final vehicleState = ref.watch(assignedVehicleProvider);

    final body = SafeArea(
      top: !inShell,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: routeState.when(
            loading: () => const _RouteLoading(),
            error: (error, _) => _RouteError(
              message: error is ApiException
                  ? error.message
                  : 'Could not load route details. Please try again.',
              onRetry: () => ref.invalidate(assignedRouteProvider),
            ),
            data: (route) => route == null
                ? _NoRoute(onRetry: () => ref.invalidate(assignedRouteProvider))
                : _RouteContent(
                    route: route,
                    vehicleState: vehicleState,
                    tileProvider: tileProvider,
                    inShell: inShell,
                  ),
          ),
        ),
      ),
    );

    if (inShell) return body;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: TrackLineAppBar(
        leading: TrackLineBackButton(
          tooltip: 'Back to dashboard',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/session');
            }
          },
        ),
        title: 'Assigned route details',
        subtitle: 'Route',
      ),
      body: body,
    );
  }
}

class _RouteLoading extends StatelessWidget {
  const _RouteLoading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading assigned route',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: const [
          AppSkeleton(height: 180, borderRadius: AppRadius.xl),
          SizedBox(height: AppSpacing.md),
          AppSkeleton(height: 180, borderRadius: AppRadius.xl),
          SizedBox(height: AppSpacing.md),
          AppSkeleton(height: 220, borderRadius: AppRadius.xl),
        ],
      ),
    );
  }
}

class _RouteError extends StatelessWidget {
  const _RouteError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ErrorState(
            message: message,
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}

class _NoRoute extends StatelessWidget {
  const _NoRoute({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: EmptyState(
            icon: Icons.alt_route_rounded,
            title: 'No assigned route',
            message: 'No route is currently assigned to your account.',
            actionLabel: 'Refresh',
            onAction: onRetry,
          ),
        ),
      ),
    );
  }
}

class _RouteContent extends ConsumerWidget {
  const _RouteContent({
    required this.route,
    required this.vehicleState,
    required this.tileProvider,
    required this.inShell,
  });

  final AssignedRoute route;
  final AsyncValue<AssignedVehicle?> vehicleState;
  final TileProvider? tileProvider;
  final bool inShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackingState = ref.watch(vehicleTrackingProvider);
    final mapData = RouteMapData.fromRoute(route);
    final distanceKm = _computeRouteDistanceKm(mapData);

    final summaryCard = _RouteSummaryCard(
      route: route,
      distanceKm: distanceKm,
    );
    final mapPreviewCard = _RouteMapPreviewCard(
      route: route,
      mapData: mapData,
      vehicleLocation: trackingState.location,
      tileProvider: tileProvider,
    );
    final vehicleCard = _VehicleProfileCard(
      vehicleState: vehicleState,
      trackingState: trackingState,
    );
    final timelineCard = _WaypointTimelineCard(route: route);
    final actionButtons = _RouteActionButtons(inShell: inShell);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AppSpacing.desktopBreakpoint;
        if (isWide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      summaryCard,
                      const SizedBox(height: AppSpacing.lg),
                      mapPreviewCard,
                      const SizedBox(height: AppSpacing.lg),
                      vehicleCard,
                      const SizedBox(height: AppSpacing.lg),
                      actionButtons,
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xl),
                Expanded(
                  flex: 6,
                  child: timelineCard,
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            summaryCard,
            const SizedBox(height: AppSpacing.md),
            mapPreviewCard,
            const SizedBox(height: AppSpacing.md),
            vehicleCard,
            const SizedBox(height: AppSpacing.md),
            timelineCard,
            const SizedBox(height: AppSpacing.lg),
            actionButtons,
          ],
        );
      },
    );
  }

  double? _computeRouteDistanceKm(RouteMapData mapData) {
    if (mapData.points.length < 2) return null;
    const distance = Distance();
    var totalMeters = 0.0;
    for (var i = 0; i < mapData.points.length - 1; i++) {
      totalMeters += distance.as(
        LengthUnit.Meter,
        mapData.points[i].location,
        mapData.points[i + 1].location,
      );
    }
    return totalMeters / 1000.0;
  }
}

class _RouteSummaryCard extends StatelessWidget {
  const _RouteSummaryCard({
    required this.route,
    required this.distanceKm,
  });

  final AssignedRoute route;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hasDescription =
        route.description != null && route.description!.trim().isNotEmpty;

    return SectionCard(
      borderRadius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              const StatusBadge(
                label: 'Assigned Route',
                tone: StatusBadgeTone.live,
              ),
              Text(
                'Route ID ${route.id}',
                style: AppTypography.telemetry(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(route.name, style: textTheme.headlineMedium),
          if (hasDescription) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(route.description!, style: textTheme.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.lg),
          _CorridorStopRow(
            icon: Icons.trip_origin_rounded,
            iconColor: colors.primary,
            label: 'Starting location',
            value: route.startName,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 2,
                height: 16,
                color: colors.outlineVariant,
              ),
            ),
          ),
          _CorridorStopRow(
            icon: Icons.location_on_rounded,
            iconColor: colors.secondaryContainer,
            label: 'Destination',
            value: route.endName,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'Distance',
                  value: distanceKm != null
                      ? '${distanceKm!.toStringAsFixed(1)} km'
                      : '--',
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 2,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: MetricTile(
                  label: 'Waypoints',
                  value:
                      '${route.points.length} ${route.points.length == 1 ? 'Point' : 'Points'}',
                  valueColor: colors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CorridorStopRow extends StatelessWidget {
  const _CorridorStopRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            icon,
            size: 20,
            color: iconColor,
            semanticLabel: label,
          ),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.bodySmall),
              const SizedBox(height: 1),
              Text(value, style: textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _RouteMapPreviewCard extends StatelessWidget {
  const _RouteMapPreviewCard({
    required this.route,
    required this.mapData,
    required this.vehicleLocation,
    required this.tileProvider,
  });

  final AssignedRoute route;
  final RouteMapData mapData;
  final VehicleLocation? vehicleLocation;
  final TileProvider? tileProvider;

  static final TileProvider _defaultTileProvider = NetworkTileProvider();

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('TestWidgets');

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (mapData.points.isEmpty) {
      return const EmptyState(
        icon: Icons.location_off_outlined,
        message: 'No route points are available to preview on the map.',
      );
    }

    // Avoid firing live HTTP tile requests in standalone widget tests that do
    // not pass a mock TileProvider.
    if (tileProvider == null && _isWidgetTest) {
      return SectionCard(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Container(
          height: 140,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(
                Icons.map_outlined,
                color: colors.primary,
                semanticLabel: 'Route map preview',
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  '${route.startName} to ${route.endName} '
                  '(${mapData.points.length} mapped points)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final locations =
        mapData.points.map((point) => point.location).toList(growable: false);
    final hasDistinctLocations =
        locations.length > 1 && locations.any((p) => p != locations[0]);

    return SectionCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderRadius: AppRadius.xl,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          height: 184,
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  crs: const SingleWorldEpsg3857(),
                  initialCenter: locations.first,
                  initialZoom: 13.5,
                  initialCameraFit: hasDistinctLocations
                      ? CameraFit.coordinates(
                          coordinates: locations,
                          padding: const EdgeInsets.all(36),
                          maxZoom: 16,
                        )
                      : null,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.gps_tracker_app',
                    maxZoom: 19,
                    tileProvider: tileProvider ?? _defaultTileProvider,
                  ),
                  if (mapData.polylinePoints.length >= 2)
                    PolylineLayer(
                      drawInSingleWorld: true,
                      polylines: [
                        Polyline(
                          points: mapData.polylinePoints,
                          color: colors.secondaryContainer,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      for (final point in mapData.points)
                        Marker(
                          point: point.location,
                          width: 24,
                          height: 24,
                          child: Semantics(
                            label: point.label,
                            child: Container(
                              decoration: BoxDecoration(
                                color: point.kind == RouteMapPointKind.start
                                    ? colors.primary
                                    : point.kind ==
                                            RouteMapPointKind.destination
                                        ? colors.error
                                        : colors.secondary,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                        ),
                      if (vehicleLocation?.hasCoordinates ?? false)
                        Marker(
                          point: LatLng(
                            vehicleLocation!.latitude!,
                            vehicleLocation!.longitude!,
                          ),
                          width: 28,
                          height: 28,
                          child: Semantics(
                            label: 'Current vehicle location',
                            child: Container(
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2.5),
                              ),
                              child: const Icon(
                                Icons.navigation_rounded,
                                color: Colors.white,
                                size: 14,
                                semanticLabel: 'Vehicle marker',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: StatusBadge(
                  label: vehicleLocation?.vehicleId ?? route.name,
                  tone: StatusBadgeTone.live,
                  uppercase: false,
                ),
              ),
              if (vehicleLocation?.speed != null)
                Positioned(
                  bottom: AppSpacing.sm,
                  left: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.inverseSurface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.speed_rounded,
                          size: 14,
                          color: colors.primaryFixed,
                          semanticLabel: 'Vehicle speed',
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${vehicleLocation!.speed!.toStringAsFixed(1)} km/h',
                          style: AppTypography.telemetry(
                            fontSize: 12,
                            color: colors.inverseOnSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VehicleProfileCard extends StatelessWidget {
  const _VehicleProfileCard({
    required this.vehicleState,
    required this.trackingState,
  });

  final AsyncValue<AssignedVehicle?> vehicleState;
  final VehicleTrackingState trackingState;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return vehicleState.when(
      loading: () => const SectionCard(child: AppSkeleton(height: 44)),
      error: (_, __) => const SizedBox.shrink(),
      data: (vehicle) {
        if (vehicle == null) return const SizedBox.shrink();
        final isOnline =
            trackingState.location?.status == VehicleLocationStatus.online;
        return SectionCard(
          borderRadius: AppRadius.xl,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: colors.primary,
                  size: 24,
                  semanticLabel: 'Assigned vehicle',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          vehicle.code,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                          ),
                          child: Text(
                            vehicle.plate,
                            style: AppTypography.telemetry(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Assigned fleet vehicle',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: isOnline ? 'Online' : 'Standby',
                tone: isOnline ? StatusBadgeTone.live : StatusBadgeTone.neutral,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WaypointTimelineCard extends StatelessWidget {
  const _WaypointTimelineCard({required this.route});

  final AssignedRoute route;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SectionCard(
      borderRadius: AppRadius.xl,
      title: 'Waypoint Sequence',
      trailing: Text(
        'Step-by-step',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
      ),
      child: route.points.isEmpty
          ? const EmptyState(
              icon: Icons.timeline_rounded,
              message: 'No route points are available for this route.',
            )
          : Column(
              children: List.generate(
                route.points.length,
                (index) => _RoutePointTile(
                  point: route.points[index],
                  isFirst: index == 0,
                  isLast: index == route.points.length - 1,
                ),
              ),
            ),
    );
  }
}

class _RoutePointTile extends StatelessWidget {
  const _RoutePointTile({
    required this.point,
    required this.isFirst,
    required this.isLast,
  });

  final AssignedRoutePoint point;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final nodeColor = isFirst
        ? colors.primaryContainer
        : isLast
            ? colors.secondary
            : colors.primary;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: nodeColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.surfaceContainerLowest,
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.shadowColor,
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '${point.seq}',
                  style: AppTypography.telemetry(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: colors.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md + 2),
              child: TrackLineInsetPanel(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Point ${point.seq}', style: textTheme.titleSmall),
                        const Spacer(),
                        if (isFirst)
                          const StatusBadge(
                            label: 'Start',
                            tone: StatusBadgeTone.live,
                            showDot: false,
                          )
                        else if (isLast)
                          const StatusBadge(
                            label: 'End',
                            tone: StatusBadgeTone.active,
                            showDot: false,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 6,
                      children: [
                        _CoordChip(text: 'Latitude: ${point.lat}'),
                        _CoordChip(text: 'Longitude: ${point.lng}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoordChip extends StatelessWidget {
  const _CoordChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        text,
        style: AppTypography.telemetry(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _RouteActionButtons extends StatelessWidget {
  const _RouteActionButtons({required this.inShell});

  final bool inShell;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: AppSpacing.minTouchTarget,
          child: FilledButton.icon(
            onPressed: () => context.push('/route-map'),
            icon: const Icon(
              Icons.near_me_rounded,
              size: 20,
              semanticLabel: 'View on map',
            ),
            label: const Text('View on map'),
          ),
        ),
        if (inShell) ...[
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: AppSpacing.minTouchTarget,
            child: OutlinedButton.icon(
              onPressed: () => context.go('/session'),
              icon: const Icon(
                Icons.navigation_outlined,
                size: 20,
                semanticLabel: 'Open live tracking tab',
              ),
              label: const Text('Open live tracking'),
            ),
          ),
        ],
      ],
    );
  }
}
