import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../../../app/widgets/route_progress_card.dart';
import '../../../app/widgets/trackline_components.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/map/single_world_crs.dart';
import '../../tracking/application/vehicle_tracking_provider.dart';
import '../../tracking/data/vehicle_location.dart';
import '../application/route_map_data.dart';
import '../application/route_providers.dart';
import '../data/assigned_route.dart';

class RouteMapScreen extends ConsumerWidget {
  const RouteMapScreen({
    super.key,
    this.tileProvider,
  });

  final TileProvider? tileProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final routeState = ref.watch(assignedRouteProvider);

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: TrackLineAppBar(
        leading: TrackLineBackButton(
          tooltip: 'Back to route details',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/route-details');
            }
          },
        ),
        title: 'Assigned route map',
        subtitle: 'Live Corridor',
      ),
      body: SafeArea(
        child: routeState.when(
          loading: () => const _MapLoading(),
          error: (error, stackTrace) => _MapError(
            message: error is ApiException
                ? error.message
                : 'Could not load route details. Please try again.',
            onRetry: () => ref.invalidate(assignedRouteProvider),
          ),
          data: (route) {
            if (route == null) return const _NoAssignedRoute();

            final mapData = RouteMapData.fromRoute(route);
            if (mapData.points.isEmpty) return const _NoValidCoordinates();

            return _RouteMapCanvas(
              route: route,
              mapData: mapData,
              tileProvider: tileProvider,
            );
          },
        ),
      ),
    );
  }
}

class _MapLoading extends StatelessWidget {
  const _MapLoading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading route map',
      child: const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppSkeleton(height: 24, width: 200),
            SizedBox(height: AppSpacing.md),
            AppSkeleton(height: 220),
          ],
        ),
      ),
    );
  }
}

class _MapError extends StatelessWidget {
  const _MapError({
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
          constraints: const BoxConstraints(maxWidth: 420),
          child: ErrorState(
            message: message,
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}

class _NoAssignedRoute extends StatelessWidget {
  const _NoAssignedRoute();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const EmptyState(
            icon: Icons.alt_route_rounded,
            message: 'No route is currently assigned to your account.',
          ),
        ),
      ),
    );
  }
}

class _NoValidCoordinates extends StatelessWidget {
  const _NoValidCoordinates();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const EmptyState(
            icon: Icons.location_off_outlined,
            message: 'This route has no valid coordinates to display.',
          ),
        ),
      ),
    );
  }
}

class _RouteMapCanvas extends StatefulWidget {
  const _RouteMapCanvas({
    required this.route,
    required this.mapData,
    required this.tileProvider,
  });

  final AssignedRoute route;
  final RouteMapData mapData;
  final TileProvider? tileProvider;

  @override
  State<_RouteMapCanvas> createState() => _RouteMapCanvasState();
}

class _RouteMapCanvasState extends State<_RouteMapCanvas> {
  final MapController _mapController = MapController();
  late final TileProvider _tileProvider =
      widget.tileProvider ?? NetworkTileProvider();
  bool _mapReady = false;

  late List<LatLng> _locations;
  late bool _hasDistinctLocations;
  late List<Polyline> _routePolylines;
  late List<Marker> _routeMarkers;

  @override
  void initState() {
    super.initState();
    _syncRouteGeometry();
  }

  @override
  void didUpdateWidget(covariant _RouteMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mapData != widget.mapData) {
      _syncRouteGeometry();
    }
  }

  void _syncRouteGeometry() {
    _locations = widget.mapData.points
        .map((point) => point.location)
        .toList(growable: false);
    _hasDistinctLocations = _locations.length > 1 &&
        _locations.any((point) => point != _locations[0]);
    _routePolylines = widget.mapData.polylinePoints.length >= 2
        ? [
            Polyline(
              points: widget.mapData.polylinePoints,
              color: AppColors.light.secondaryContainer,
              strokeWidth: 4,
            ),
          ]
        : const [];
    _routeMarkers = widget.mapData.points
        .map(_buildMarker)
        .toList(growable: false);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight;
        final hasFiniteHeight = maxHeight.isFinite && maxHeight > 0;
        final minMapHeight = hasFiniteHeight ? math.min(200.0, maxHeight * 0.45) : 0.0;
        final panelMaxHeight = hasFiniteHeight
            ? math.max(140.0, maxHeight - minMapHeight)
            : double.infinity;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  crs: const SingleWorldEpsg3857(),
                  initialCenter: _locations.first,
                  initialZoom: 14,
                  initialCameraFit: _hasDistinctLocations
                      ? CameraFit.coordinates(
                          coordinates: _locations,
                          padding: const EdgeInsets.all(52),
                          maxZoom: 16,
                        )
                      : null,
                  minZoom: 2,
                  maxZoom: 19,
                  onMapReady: () {
                    if (mounted) setState(() => _mapReady = true);
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.gps_tracker_app',
                    maxZoom: 19,
                    tileProvider: _tileProvider,
                  ),
                  if (_routePolylines.isNotEmpty)
                    PolylineLayer(
                      drawInSingleWorld: true,
                      polylines: _routePolylines,
                    ),
                  MarkerLayer(markers: _routeMarkers),
                  Consumer(
                    builder: (context, ref, _) {
                      final vehicleLocation = ref.watch(
                        vehicleTrackingProvider.select((s) => s.location),
                      );
                      if (!(vehicleLocation?.hasCoordinates ?? false)) {
                        return const SizedBox.shrink();
                      }
                      return MarkerLayer(
                        markers: [_buildVehicleMarker(vehicleLocation!)],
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
              Positioned(
                top: AppSpacing.md,
                left: AppSpacing.md,
                right: 76,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: _FloatingRoutePill(route: widget.route),
                ),
              ),
              Positioned(
                top: AppSpacing.md,
                right: AppSpacing.md,
                child: Consumer(
                  builder: (context, ref, _) {
                    final trackingState = ref.watch(vehicleTrackingProvider);
                    final vehicleLocation = trackingState.location;
                    final canRecenter =
                        _mapReady && (vehicleLocation?.hasCoordinates ?? false);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _MapControlButton(
                          tooltip: 'Recenter on vehicle',
                          onPressed: canRecenter
                              ? () => _mapController.move(
                                    LatLng(
                                      vehicleLocation!.latitude!,
                                      vehicleLocation.longitude!,
                                    ),
                                    15,
                                  )
                              : null,
                          icon: Icons.my_location_rounded,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        StatusBadge(
                          label: trackingState.isTracking ? 'Live' : 'Paused',
                          tone: trackingState.isTracking
                              ? StatusBadgeTone.live
                              : StatusBadgeTone.neutral,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: panelMaxHeight),
          child: Consumer(
            builder: (context, ref, _) {
              final trackingState = ref.watch(vehicleTrackingProvider);
              return _VehicleTrackingPanel(
                route: widget.route,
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
              );
            },
          ),
        ),
          ],
        );
      },
    );
  }

  Marker _buildVehicleMarker(VehicleLocation location) {
    final colors = AppColors.light;
    return Marker(
      key: const ValueKey('current-vehicle-location'),
      point: LatLng(location.latitude!, location.longitude!),
      width: 56,
      height: 56,
      child: Semantics(
        label: 'Current vehicle location',
        child: Tooltip(
          message: 'Current vehicle location',
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.directions_bus_rounded,
                    color: Colors.white,
                    size: 19,
                    semanticLabel: 'Current vehicle marker',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Marker _buildMarker(RouteMapPoint point) {
    final colors = AppColors.light;
    final color = switch (point.kind) {
      RouteMapPointKind.start => colors.primary,
      RouteMapPointKind.stop => colors.secondary,
      RouteMapPointKind.destination => colors.inverseSurface,
    };

    return Marker(
      point: point.location,
      width: 38,
      height: 38,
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
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      point.kind == RouteMapPointKind.start
                          ? Icons.trip_origin_rounded
                          : Icons.flag_rounded,
                      color: Colors.white,
                      size: 17,
                      semanticLabel: point.label,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingRoutePill extends StatelessWidget {
  const _FloatingRoutePill({required this.route});

  final AssignedRoute route;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(AppRadius.lg + 2),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.shadowColor,
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseDot(color: colors.primaryContainer, size: 8),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  route.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 1),
                Text(
                  '${route.startName} to ${route.endName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        shape: BoxShape.circle,
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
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
          size: 20,
          color: onPressed != null ? colors.primary : colors.mutedText,
          semanticLabel: tooltip,
        ),
      ),
    );
  }
}

class _VehicleTrackingPanel extends StatelessWidget {
  const _VehicleTrackingPanel({
    required this.route,
    required this.state,
    required this.onToggleTracking,
    required this.onRetry,
  });

  final AssignedRoute route;
  final VehicleTrackingState state;
  final VoidCallback onToggleTracking;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final location = state.location;
    final hasCoordinates = location?.hasCoordinates ?? false;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: colors.border)),
        boxShadow: [
          BoxShadow(
            color: colors.shadowColor,
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              RouteProgressCard(
                routeProgress: location?.routeProgress,
                isTracking: state.isTracking,
                status: location?.status,
                isLoading: state.isLoading,
                routeName: route.name,
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              ),
              Row(
                children: [
                  PulseDot(
                    color: state.isTracking ? colors.primary : colors.outline,
                    size: 8,
                    animate: state.isTracking,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.isTracking
                          ? 'Live tracking active'
                          : 'Tracking stopped',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  SizedBox(
                    height: AppSpacing.minTouchTarget,
                    child: TextButton.icon(
                      onPressed: onToggleTracking,
                      style: TextButton.styleFrom(
                        backgroundColor: state.isTracking
                            ? colors.surfaceContainerLow
                            : colors.liveTint,
                        foregroundColor: colors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: Icon(
                        state.isTracking
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 18,
                        semanticLabel: state.isTracking ? 'Stop' : 'Start',
                      ),
                      label: Text(state.isTracking ? 'Stop' : 'Start'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Retry location update',
                    onPressed: state.isTracking ? onRetry : null,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surfaceContainerLow,
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                    ),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      semanticLabel: 'Retry location update',
                    ),
                  ),
                ],
              ),
              if (state.isLoading && location == null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: const LinearProgressIndicator(minHeight: 4),
                ),
              ],
              const SizedBox(height: 8),
              if (location == null)
                const TrackLineInsetPanel(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Text('Waiting for the first GPS response.'),
                )
              else
                TrackLineInsetPanel(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Vehicle status: ${location.status.name}',
                              style: textTheme.titleSmall?.copyWith(
                                color: location.status ==
                                        VehicleLocationStatus.online
                                    ? colors.primary
                                    : colors.error,
                              ),
                            ),
                          ),
                          StatusBadge(
                            label: location.status.name,
                            tone:
                                location.status == VehicleLocationStatus.online
                                    ? StatusBadgeTone.live
                                    : StatusBadgeTone.error,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (!hasCoordinates)
                        Text(
                          'No GPS location is available yet.',
                          style: textTheme.bodySmall,
                        )
                      else
                        Wrap(
                          spacing: 14,
                          runSpacing: 4,
                          children: [
                            if (location.speed != null)
                              Text(
                                'Speed: ${location.speed!.toStringAsFixed(1)} km/h',
                                style: AppTypography.telemetry(
                                  fontSize: 13,
                                  color: colors.onSurface,
                                ),
                              ),
                            Text(
                              'GPS time: ${_formatLocalTime(context, location.timestamp)}',
                              style: AppTypography.telemetry(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                state.lastSuccessfulUpdateAt == null
                    ? 'No successful update yet.'
                    : 'Last checked: '
                        '${_formatLocalTime(context, state.lastSuccessfulUpdateAt)}',
                style: textTheme.bodySmall,
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 6),
                Text(
                  state.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(color: colors.error),
                ),
              ],
            ],
            ),
          ),
        ),
      ),
    );
  }
}

String _formatLocalTime(BuildContext context, DateTime? timestamp) {
  if (timestamp == null) return 'Unavailable';

  final localTime = timestamp.toLocal();
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatFullDate(localTime)} '
      '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(localTime))}';
}
