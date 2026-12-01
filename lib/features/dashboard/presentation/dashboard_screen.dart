import 'dart:async';
import 'dart:math' as math;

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
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../../auth/data/current_user.dart';
import '../../route/application/route_map_data.dart';
import '../../route/application/route_providers.dart';
import '../../route/data/assigned_route.dart';
import '../../tracking/application/vehicle_tracking_provider.dart';
import '../../tracking/data/vehicle_location.dart';
import '../../vehicle/data/assigned_vehicle.dart';
import '../application/dashboard_providers.dart';

/// Map-first Live tracking screen combining vehicle telemetry, assigned route
/// map, and live polling controls.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({
    super.key,
    this.tileProvider,
  });

  final TileProvider? tileProvider;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final MapController _mapController = MapController();
  late final TileProvider _tileProvider =
      widget.tileProvider ?? NetworkTileProvider();
  bool _mapReady = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final inShell = TrackLineShellScope.of(context);
    final authState = ref.watch(authControllerProvider);
    final vehicleState = ref.watch(assignedVehicleProvider);
    final routeState = ref.watch(assignedRouteProvider);
    final user = authState.currentUser;

    final body = SafeArea(
      top: !inShell,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= AppSpacing.desktopBreakpoint;
          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _LiveMapViewport(
                    mapController: _mapController,
                    tileProvider: _tileProvider,
                    routeState: routeState,
                    mapReady: _mapReady,
                    onMapReady: () {
                      if (mounted) setState(() => _mapReady = true);
                    },
                    onRetryRoute: () => ref.invalidate(assignedRouteProvider),
                  ),
                ),
                Container(
                  width: 400,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLowest,
                    border: Border(left: BorderSide(color: colors.divider)),
                  ),
                  child: _TelemetryPanelContent(
                    user: user,
                    isLoggingOut: authState.status == AuthStatus.loggingOut,
                    vehicleState: vehicleState,
                    routeState: routeState,
                    mapController: _mapController,
                    mapReady: _mapReady,
                    onRetryVehicle: () =>
                        ref.invalidate(assignedVehicleProvider),
                    onLogout: () => unawaited(
                      ref.read(authControllerProvider.notifier).logout(),
                    ),
                    inShell: inShell,
                  ),
                ),
              ],
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: _LiveMapViewport(
                  mapController: _mapController,
                  tileProvider: _tileProvider,
                  routeState: routeState,
                  mapReady: _mapReady,
                  onMapReady: () {
                    if (mounted) setState(() => _mapReady = true);
                  },
                  onRetryRoute: () => ref.invalidate(assignedRouteProvider),
                ),
              ),
              DraggableScrollableSheet(
                initialChildSize: 0.48,
                minChildSize: 0.18,
                maxChildSize: 0.90,
                snap: true,
                snapSizes: const [0.18, 0.48, 0.90],
                builder: (context, scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLowest,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.sheet),
                      ),
                      border: Border(top: BorderSide(color: colors.border)),
                      boxShadow: [
                        BoxShadow(
                          color: colors.shadowColor,
                          blurRadius: 24,
                          offset: const Offset(0, -6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.sm + 2,
                            bottom: AppSpacing.xs,
                          ),
                          child: Semantics(
                            label: 'Drag telemetry sheet handle',
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: colors.outlineVariant,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _TelemetryPanelContent(
                            scrollController: scrollController,
                            user: user,
                            isLoggingOut:
                                authState.status == AuthStatus.loggingOut,
                            vehicleState: vehicleState,
                            routeState: routeState,
                            mapController: _mapController,
                            mapReady: _mapReady,
                            onRetryVehicle: () =>
                                ref.invalidate(assignedVehicleProvider),
                            onLogout: () => unawaited(
                              ref
                                  .read(authControllerProvider.notifier)
                                  .logout(),
                            ),
                            inShell: inShell,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );

    if (inShell) return body;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: const TrackLineAppBar(
        title: 'TrackLine',
        subtitle: 'Live',
        showBrandMark: true,
        trailing: StatusBadge(label: 'Live', tone: StatusBadgeTone.live),
      ),
      body: body,
    );
  }
}

class _LiveMapViewport extends ConsumerStatefulWidget {
  const _LiveMapViewport({
    required this.mapController,
    required this.tileProvider,
    required this.routeState,
    required this.mapReady,
    required this.onMapReady,
    required this.onRetryRoute,
  });

  final MapController mapController;
  final TileProvider tileProvider;
  final AsyncValue<AssignedRoute?> routeState;
  final bool mapReady;
  final VoidCallback onMapReady;
  final VoidCallback onRetryRoute;

  @override
  ConsumerState<_LiveMapViewport> createState() => _LiveMapViewportState();
}

class _LiveMapViewportState extends ConsumerState<_LiveMapViewport> {
  AssignedRoute? _cachedRoute;
  List<LatLng> _locations = const [];
  bool _hasDistinctLocations = false;
  List<Polyline> _polylines = const [];
  List<Marker> _routeMarkers = const [];

  void _syncRoute(AssignedRoute? route, AppColors colors) {
    if (identical(route, _cachedRoute)) return;
    _cachedRoute = route;
    if (route == null) {
      _locations = const [];
      _hasDistinctLocations = false;
      _polylines = const [];
      _routeMarkers = const [];
      return;
    }

    final mapData = RouteMapData.fromRoute(route);
    _locations =
        mapData.points.map((point) => point.location).toList(growable: false);
    _hasDistinctLocations = _locations.length > 1 &&
        _locations.any((point) => point != _locations[0]);
    _polylines = mapData.polylinePoints.length >= 2
        ? [
            Polyline(
              points: mapData.polylinePoints,
              color: colors.secondaryContainer,
              strokeWidth: 4.5,
            ),
          ]
        : const [];
    _routeMarkers = mapData.points
        .map((point) => _buildRouteMarker(point, colors))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final vehicleLocation = ref.watch(
      vehicleTrackingProvider.select((state) => state.location),
    );
    final route = widget.routeState.asData?.value;
    _syncRoute(route, colors);

    final hasVehicleCoords = vehicleLocation?.hasCoordinates ?? false;
    final hasRoutePoints = _locations.isNotEmpty;

    if (widget.routeState.isLoading && !hasVehicleCoords) {
      return Semantics(
        label: 'Loading route map',
        child: Container(
          color: colors.surfaceContainerLow,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppSkeleton(height: 20, width: 180),
              SizedBox(height: AppSpacing.md),
              AppSkeleton(height: 160),
            ],
          ),
        ),
      );
    }

    if (widget.routeState.hasError && !hasVehicleCoords) {
      final error = widget.routeState.error;
      final message = error is ApiException
          ? error.message
          : 'Could not load route map. Please try again.';
      return Container(
        color: colors.surfaceContainerLow,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ErrorState(
              message: message,
              onRetry: widget.onRetryRoute,
            ),
          ),
        ),
      );
    }

    if (!hasRoutePoints && !hasVehicleCoords) {
      return Container(
        color: colors.surfaceContainerLow,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: EmptyState(
              icon: Icons.map_outlined,
              title: route == null
                  ? 'No route assigned'
                  : 'No valid coordinates',
              message: route == null
                  ? 'No route is currently assigned to your account.'
                  : 'This route has no valid coordinates to display.',
              actionLabel: 'Refresh map',
              onAction: widget.onRetryRoute,
            ),
          ),
        ),
      );
    }

    final initialCenter = hasRoutePoints
        ? _locations.first
        : LatLng(vehicleLocation!.latitude!, vehicleLocation.longitude!);

    return Stack(
      children: [
        FlutterMap(
          mapController: widget.mapController,
          options: MapOptions(
            crs: const SingleWorldEpsg3857(),
            initialCenter: initialCenter,
            initialZoom: 14,
            initialCameraFit: _hasDistinctLocations
                ? CameraFit.coordinates(
                    coordinates: _locations,
                    padding: const EdgeInsets.all(56),
                    maxZoom: 16,
                  )
                : null,
            minZoom: 2,
            maxZoom: 19,
            onMapReady: widget.onMapReady,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.gps_tracker_app',
              maxZoom: 19,
              tileProvider: widget.tileProvider,
            ),
            if (_polylines.isNotEmpty)
              PolylineLayer(
                drawInSingleWorld: true,
                polylines: _polylines,
              ),
            if (_routeMarkers.isNotEmpty) MarkerLayer(markers: _routeMarkers),
            Consumer(
              builder: (context, ref, _) {
                final liveLocation = ref.watch(
                  vehicleTrackingProvider.select((s) => s.location),
                );
                if (!(liveLocation?.hasCoordinates ?? false)) {
                  return const SizedBox.shrink();
                }
                return MarkerLayer(
                  markers: [_buildVehicleMarker(liveLocation!, colors)],
                );
              },
            ),
            DefaultTextStyle.merge(
              style: const TextStyle(fontSize: 8.5),
              child: const SimpleAttributionWidget(
                source: Text('OpenStreetMap contributors'),
                alignment: Alignment.bottomRight,
              ),
            ),
          ],
        ),
        if (route != null)
          Positioned(
            top: AppSpacing.md,
            left: AppSpacing.md,
            right: 140,
            child: Align(
              alignment: Alignment.topLeft,
              child: _FloatingCorridorPill(route: route),
            ),
          ),
        Positioned(
          top: AppSpacing.md,
          right: AppSpacing.md,
          child: Consumer(
            builder: (context, ref, _) {
              final trackingState = ref.watch(vehicleTrackingProvider);
              final liveLocation = trackingState.location;
              final canRecenter =
                  widget.mapReady && (liveLocation?.hasCoordinates ?? false);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _TrackingHudPill(
                    isTracking: trackingState.isTracking,
                    onToggle: () {
                      final controller =
                          ref.read(vehicleTrackingProvider.notifier);
                      if (trackingState.isTracking) {
                        controller.stopTracking();
                      } else {
                        controller.startTracking();
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _MapHudIconButton(
                    tooltip: 'Recenter on vehicle',
                    icon: Icons.my_location_rounded,
                    onPressed: canRecenter
                        ? () => widget.mapController.move(
                              LatLng(
                                liveLocation!.latitude!,
                                liveLocation.longitude!,
                              ),
                              15,
                            )
                        : null,
                  ),
                  if (_hasDistinctLocations) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _MapHudIconButton(
                      tooltip: 'Fit assigned route',
                      icon: Icons.layers_outlined,
                      onPressed: widget.mapReady
                          ? () => widget.mapController.fitCamera(
                                CameraFit.coordinates(
                                  coordinates: _locations,
                                  padding: const EdgeInsets.all(56),
                                  maxZoom: 16,
                                ),
                              )
                          : null,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Marker _buildRouteMarker(RouteMapPoint point, AppColors colors) {
    final color = switch (point.kind) {
      RouteMapPointKind.start => colors.secondary,
      RouteMapPointKind.stop => colors.primaryContainer,
      RouteMapPointKind.destination => colors.error,
    };

    return Marker(
      point: point.location,
      width: 36,
      height: 36,
      child: Semantics(
        label: '${point.label} marker',
        child: Tooltip(
          message: point.label,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: colors.shadowColor,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: point.kind == RouteMapPointKind.stop
                  ? Text(
                      '${point.sequence}',
                      style: AppTypography.telemetry(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      point.kind == RouteMapPointKind.start
                          ? Icons.trip_origin_rounded
                          : Icons.flag_rounded,
                      color: Colors.white,
                      size: 16,
                      semanticLabel: point.label,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Marker _buildVehicleMarker(VehicleLocation location, AppColors colors) {
    final speedText =
        location.speed != null ? '${location.speed!.toStringAsFixed(0)} km/h' : null;
    final callout =
        speedText != null ? '${location.vehicleId} · $speedText' : location.vehicleId;

    return Marker(
      key: const ValueKey('current-vehicle-location'),
      point: LatLng(location.latitude!, location.longitude!),
      width: 140,
      height: 82,
      child: Semantics(
        label: 'Current vehicle location $callout',
        child: Tooltip(
          message: 'Current vehicle location',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.inverseSurface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: [
                    BoxShadow(
                      color: colors.shadowColor,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PulseDot(
                      color: colors.primaryFixed,
                      size: 5,
                      animate: false,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        callout,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.telemetry(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: colors.inverseOnSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.8),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                        size: 18,
                        semanticLabel: 'Vehicle direction marker',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingCorridorPill extends StatelessWidget {
  const _FloatingCorridorPill({required this.route});

  final AssignedRoute route;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.trip_origin_rounded,
            size: 15,
            color: colors.primary,
            semanticLabel: 'Route corridor',
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              '${route.startName} → ${route.endName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingHudPill extends StatelessWidget {
  const _TrackingHudPill({
    required this.isTracking,
    required this.onToggle,
  });

  final bool isTracking;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.surfaceContainerLowest.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: colors.border),
      ),
      elevation: 2,
      shadowColor: colors.shadowColor,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PulseDot(
                  color: isTracking ? colors.primaryContainer : colors.outline,
                  size: 7,
                  animate: isTracking,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  isTracking ? 'Tracking ON' : 'Paused',
                  style: AppTypography.telemetry(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isTracking ? colors.primary : colors.onSurfaceVariant,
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

class _MapHudIconButton extends StatelessWidget {
  const _MapHudIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.surfaceContainerLowest.withValues(alpha: 0.96),
      shape: CircleBorder(side: BorderSide(color: colors.border)),
      elevation: 2,
      shadowColor: colors.shadowColor,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
        ),
        icon: Icon(
          icon,
          size: 21,
          color: onPressed != null ? colors.primary : colors.mutedText,
          semanticLabel: tooltip,
        ),
      ),
    );
  }
}

class _TelemetryPanelContent extends ConsumerWidget {
  const _TelemetryPanelContent({
    this.scrollController,
    required this.user,
    required this.isLoggingOut,
    required this.vehicleState,
    required this.routeState,
    required this.mapController,
    required this.mapReady,
    required this.onRetryVehicle,
    required this.onLogout,
    required this.inShell,
  });

  final ScrollController? scrollController;
  final CurrentUser? user;
  final bool isLoggingOut;
  final AsyncValue<AssignedVehicle?> vehicleState;
  final AsyncValue<AssignedRoute?> routeState;
  final MapController mapController;
  final bool mapReady;
  final VoidCallback onRetryVehicle;
  final VoidCallback onLogout;
  final bool inShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final trackingState = ref.watch(vehicleTrackingProvider);
    final location = trackingState.location;
    final route = routeState.asData?.value;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        vehicleState.when(
          loading: () => Semantics(
            label: 'Loading assigned vehicle',
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSkeleton(height: 44),
                SizedBox(height: AppSpacing.md),
                AppSkeleton(height: 96),
              ],
            ),
          ),
          error: (error, _) => ErrorState(
            message: error is ApiException
                ? error.message
                : 'Could not load vehicle information. Please try again.',
            onRetry: onRetryVehicle,
          ),
          data: (vehicle) => vehicle == null
              ? const EmptyState(
                  icon: Icons.directions_car_outlined,
                  message: 'No vehicle is currently assigned to your account.',
                )
              : _VehicleHeaderRow(
                  vehicle: vehicle,
                  trackingState: trackingState,
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        _TrackingControlBar(
          state: trackingState,
          onToggleTracking: () {
            final controller = ref.read(vehicleTrackingProvider.notifier);
            if (trackingState.isTracking) {
              controller.stopTracking();
            } else {
              controller.startTracking();
            }
          },
          onRetry: () => ref.read(vehicleTrackingProvider.notifier).retry(),
        ),
        if (trackingState.errorMessage != null) ...[
          const SizedBox(height: AppSpacing.md),
          ErrorState(
            message: trackingState.errorMessage!,
            onRetry: trackingState.isTracking
                ? () => ref.read(vehicleTrackingProvider.notifier).retry()
                : null,
          ),
        ],
        if (location?.status == VehicleLocationStatus.offline) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.warningBg,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.tertiary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.wifi_off_rounded,
                  size: 18,
                  color: colors.tertiary,
                  semanticLabel: 'Vehicle offline',
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Vehicle is currently offline. Showing last known telemetry.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.tertiary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _SpeedHeroCard(state: trackingState),
        if (route != null) ...[
          const SizedBox(height: AppSpacing.md),
          _RouteProgressCard(route: route, location: location),
        ],
        const SizedBox(height: AppSpacing.md),
        _QuickActionGrid(
          canRecenter: mapReady && (location?.hasCoordinates ?? false),
          onRouteDetails: () {
            if (inShell) {
              context.go('/route-details');
            } else {
              context.push('/route-details');
            }
          },
          onGpsHistory: () {
            if (inShell) {
              context.go('/gps-history');
            } else {
              context.push('/gps-history');
            }
          },
          onRecenter: () {
            if (location?.hasCoordinates ?? false) {
              mapController.move(
                LatLng(location!.latitude!, location.longitude!),
                15,
              );
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        _AccountSummaryCard(
          user: user,
          isLoggingOut: isLoggingOut,
          onLogout: onLogout,
        ),
      ],
    );
  }
}

class _VehicleHeaderRow extends StatelessWidget {
  const _VehicleHeaderRow({
    required this.vehicle,
    required this.trackingState,
  });

  final AssignedVehicle vehicle;
  final VehicleTrackingState trackingState;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final location = trackingState.location;
    final (badgeLabel, badgeTone, badgeIcon) = switch (location?.status) {
      VehicleLocationStatus.online => (
          'Online',
          StatusBadgeTone.live,
          Icons.wifi_rounded,
        ),
      VehicleLocationStatus.offline => (
          'Offline',
          StatusBadgeTone.error,
          Icons.wifi_off_rounded,
        ),
      null => trackingState.isLoading
          ? ('Syncing', StatusBadgeTone.active, Icons.sync_rounded)
          : trackingState.isTracking
              ? ('Standby', StatusBadgeTone.neutral, Icons.sensors_rounded)
              : ('Paused', StatusBadgeTone.neutral, Icons.pause_rounded),
    };

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.directions_bus_rounded,
                size: 16,
                color: colors.primary,
                semanticLabel: 'Assigned vehicle code',
              ),
              const SizedBox(width: 6),
              Text(
                vehicle.code,
                style: AppTypography.telemetry(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.xs + 2),
            ),
            child: Text(
              vehicle.plate,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.telemetry(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        StatusBadge(
          label: badgeLabel,
          tone: badgeTone,
          trailingIcon: badgeIcon,
        ),
      ],
    );
  }
}

class _TrackingControlBar extends StatelessWidget {
  const _TrackingControlBar({
    required this.state,
    required this.onToggleTracking,
    required this.onRetry,
  });

  final VehicleTrackingState state;
  final VoidCallback onToggleTracking;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          PulseDot(
            color: state.isTracking ? colors.primaryContainer : colors.outline,
            size: 7,
            animate: state.isTracking,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              state.isTracking ? 'Live polling active' : 'Tracking paused',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          SizedBox(
            height: AppSpacing.minTouchTarget,
            child: TextButton.icon(
              onPressed: onToggleTracking,
              style: TextButton.styleFrom(
                backgroundColor: state.isTracking
                    ? colors.surfaceContainerLowest
                    : colors.liveTint,
                foregroundColor: colors.primary,
                minimumSize: const Size(84, AppSpacing.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: Icon(
                state.isTracking
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 18,
                semanticLabel:
                    state.isTracking ? 'Stop tracking' : 'Start tracking',
              ),
              label: Text(state.isTracking ? 'Stop' : 'Start'),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: 'Refresh vehicle location',
            onPressed: state.isTracking ? onRetry : null,
            style: IconButton.styleFrom(
              backgroundColor: colors.surfaceContainerLowest,
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
            ),
            icon: Icon(
              Icons.refresh_rounded,
              size: 18,
              color: state.isTracking ? colors.primary : colors.mutedText,
              semanticLabel: 'Refresh vehicle location',
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedHeroCard extends StatelessWidget {
  const _SpeedHeroCard({required this.state});

  final VehicleTrackingState state;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final location = state.location;
    final hasCoordinates = location?.hasCoordinates ?? false;
    final speedValue = location?.speed != null
        ? location!.speed!.toStringAsFixed(1)
        : state.isLoading
            ? '--.-'
            : '0.0';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'INSTANTANEOUS VELOCITY',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelCaps(context),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              speedValue,
                              style: AppTypography.heroSpeed(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'km/h',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 14,
                          color: colors.primary,
                          semanticLabel: 'Telemetry status',
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            location == null
                                ? 'Waiting for first GPS fix'
                                : hasCoordinates
                                    ? '${location.latitude!.toStringAsFixed(5)}, '
                                        '${location.longitude!.toStringAsFixed(5)}'
                                    : 'No GPS coordinates yet',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.telemetry(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge(
                      label: state.isLoading && location == null
                          ? 'Syncing'
                          : location?.status.name ?? 'Idle',
                      tone: location?.status == VehicleLocationStatus.online
                          ? StatusBadgeTone.live
                          : location?.status == VehicleLocationStatus.offline
                              ? StatusBadgeTone.error
                              : StatusBadgeTone.active,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      state.lastSuccessfulUpdateAt == null
                          ? 'Not synced yet'
                          : 'Checked ${_formatTime(context, state.lastSuccessfulUpdateAt)}',
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    if (location?.timestamp != null)
                      Text(
                        'GPS ${_formatTime(context, location!.timestamp)}',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (state.isLoading && location == null) ...[
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: const LinearProgressIndicator(minHeight: 4),
            ),
          ],
        ],
      ),
    );
  }
}

class _RouteProgressCard extends StatelessWidget {
  const _RouteProgressCard({
    required this.route,
    required this.location,
  });

  final AssignedRoute route;
  final VehicleLocation? location;

  double _estimateProgress() {
    final points = route.points;
    if (points.length < 2 || !(location?.hasCoordinates ?? false)) return 0;

    final current = LatLng(location!.latitude!, location!.longitude!);
    const distance = Distance();
    var nearestIndex = 0;
    var minMeters = double.infinity;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      if (!p.lat.isFinite || !p.lng.isFinite) continue;
      final candidate = LatLng(p.lat, p.lng);
      if (!candidate.isValid) continue;
      final meters = distance.as(LengthUnit.Meter, current, candidate);
      if (meters < minMeters) {
        minMeters = meters;
        nearestIndex = i;
      }
    }

    return math.max(0.05, nearestIndex / (points.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final progress = _estimateProgress();
    final percent = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.route_rounded,
                size: 17,
                color: colors.primary,
                semanticLabel: 'Route progress',
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  route.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                location?.hasCoordinates ?? false
                    ? '$percent% Corridor'
                    : '${route.points.length} Stops',
                style: AppTypography.telemetry(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: (location?.hasCoordinates ?? false) ? progress : 0,
              minHeight: 7,
              backgroundColor: colors.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(colors.primary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  route.startName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              Text(
                'Origin',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: colors.secondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  route.endName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ),
              Text(
                'Dest.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionGrid extends StatelessWidget {
  const _QuickActionGrid({
    required this.canRecenter,
    required this.onRouteDetails,
    required this.onGpsHistory,
    required this.onRecenter,
  });

  final bool canRecenter;
  final VoidCallback onRouteDetails;
  final VoidCallback onGpsHistory;
  final VoidCallback onRecenter;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: _QuickTileButton(
            icon: Icons.alt_route_rounded,
            iconColor: colors.primary,
            label: 'Route Details',
            onTap: onRouteDetails,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickTileButton(
            icon: Icons.history_rounded,
            iconColor: colors.secondary,
            label: 'Telemetry Log',
            onTap: onGpsHistory,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickTileButton(
            icon: Icons.my_location_rounded,
            iconColor: canRecenter ? colors.primary : colors.mutedText,
            label: 'Recenter',
            onTap: canRecenter ? onRecenter : null,
          ),
        ),
      ],
    );
  }
}

class _QuickTileButton extends StatelessWidget {
  const _QuickTileButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: iconColor,
                  semanticLabel: label,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: onTap != null
                            ? colors.onSurface
                            : colors.mutedText,
                        fontWeight: FontWeight.w600,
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

class _AccountSummaryCard extends StatelessWidget {
  const _AccountSummaryCard({
    required this.user,
    required this.isLoggingOut,
    required this.onLogout,
  });

  final CurrentUser? user;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.liveTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person_outline_rounded,
              color: colors.primary,
              size: 20,
              semanticLabel: 'Driver account',
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? 'Signed-in user',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (user != null)
                  Text(
                    user!.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            height: AppSpacing.minTouchTarget,
            child: OutlinedButton.icon(
              onPressed: isLoggingOut ? null : onLogout,
              icon: isLoggingOut
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: 'Logging out',
                      ),
                    )
                  : Icon(
                      Icons.logout_rounded,
                      size: 16,
                      color: colors.error,
                      semanticLabel: 'Log out',
                    ),
              label: Text(isLoggingOut ? 'Logging out' : 'Log out'),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatTime(BuildContext context, DateTime? timestamp) {
  if (timestamp == null) return 'Unavailable';
  final localTime = timestamp.toLocal();
  final localizations = MaterialLocalizations.of(context);
  return localizations.formatTimeOfDay(TimeOfDay.fromDateTime(localTime));
}
