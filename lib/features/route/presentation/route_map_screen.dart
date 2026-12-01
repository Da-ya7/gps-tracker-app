import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/trackline_components.dart';
import '../../../core/errors/api_exception.dart';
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
    final routeState = ref.watch(assignedRouteProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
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
      child: const Center(child: CircularProgressIndicator()),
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
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TrackLineErrorBanner(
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
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: TrackLineCard(
          padding: EdgeInsets.all(20),
          child: Text(
            'No route is currently assigned to your account.',
            textAlign: TextAlign.center,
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
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: TrackLineCard(
          padding: EdgeInsets.all(20),
          child: Text(
            'This route has no valid coordinates to display.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _RouteMapCanvas extends ConsumerStatefulWidget {
  const _RouteMapCanvas({
    required this.route,
    required this.mapData,
    required this.tileProvider,
  });

  final AssignedRoute route;
  final RouteMapData mapData;
  final TileProvider? tileProvider;

  @override
  ConsumerState<_RouteMapCanvas> createState() => _RouteMapCanvasState();
}

class _RouteMapCanvasState extends ConsumerState<_RouteMapCanvas> {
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
    final trackingState = ref.watch(vehicleTrackingProvider);
    final locations = widget.mapData.points
        .map((point) => point.location)
        .toList(growable: false);
    final hasDistinctLocations =
        locations.length > 1 && locations.any((point) => point != locations[0]);
    final vehicleLocation = trackingState.location;
    final canRecenter = _mapReady && (vehicleLocation?.hasCoordinates ?? false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: locations.first,
                  initialZoom: 14,
                  initialCameraFit: hasDistinctLocations
                      ? CameraFit.coordinates(
                          coordinates: locations,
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
                  if (widget.mapData.polylinePoints.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: widget.mapData.polylinePoints,
                          color: AppColors.secondaryContainer,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: widget.mapData.points
                        .map(_buildMarker)
                        .toList(growable: false),
                  ),
                  if (vehicleLocation?.hasCoordinates ?? false)
                    MarkerLayer(
                      markers: [_buildVehicleMarker(vehicleLocation!)],
                    ),
                  const SimpleAttributionWidget(
                    source: Text('OpenStreetMap contributors'),
                    alignment: Alignment.bottomRight,
                  ),
                ],
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 68,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: _FloatingRoutePill(route: widget.route),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Column(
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
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.border),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14101828),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TrackLineBeaconDot(
                            color: trackingState.isTracking
                                ? AppColors.primaryContainer
                                : AppColors.outline,
                            size: 6,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            trackingState.isTracking ? 'Live' : 'Paused',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _VehicleTrackingPanel(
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
      ],
    );
  }

  Marker _buildVehicleMarker(VehicleLocation location) {
    return Marker(
      key: const ValueKey('current-vehicle-location'),
      point: LatLng(location.latitude!, location.longitude!),
      width: 56,
      height: 56,
      child: Tooltip(
        message: 'Current vehicle location',
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4000694D),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Marker _buildMarker(RouteMapPoint point) {
    final color = switch (point.kind) {
      RouteMapPointKind.start => AppColors.primary,
      RouteMapPointKind.stop => AppColors.secondary,
      RouteMapPointKind.destination => AppColors.inverseSurface,
    };

    return Marker(
      point: point.location,
      width: 38,
      height: 38,
      child: Tooltip(
        message: point.label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33101828),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: point.kind == RouteMapPointKind.stop
                ? Text(
                    '${point.sequence}',
                    style: AppTheme.telemetryStyle(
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
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14101828),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const TrackLineBeaconDot(
            color: AppColors.primaryContainer,
            size: 8,
          ),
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14101828),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 20,
          color: onPressed != null ? AppColors.primary : AppColors.mutedText,
        ),
      ),
    );
  }
}

class _VehicleTrackingPanel extends StatelessWidget {
  const _VehicleTrackingPanel({
    required this.state,
    required this.onToggleTracking,
    required this.onRetry,
  });

  final VehicleTrackingState state;
  final VoidCallback onToggleTracking;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final location = state.location;
    final hasCoordinates = location?.hasCoordinates ?? false;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x10101828),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.surfaceDim,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              TrackLineBeaconDot(
                color: state.isTracking
                    ? AppColors.primary
                    : AppColors.outline,
                size: 8,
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
              TextButton.icon(
                onPressed: onToggleTracking,
                style: TextButton.styleFrom(
                  backgroundColor: state.isTracking
                      ? AppColors.surfaceContainerLow
                      : AppColors.liveTint,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
                icon: Icon(
                  state.isTracking
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  size: 18,
                ),
                label: Text(state.isTracking ? 'Stop' : 'Start'),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Retry location update',
                onPressed: state.isTracking ? onRetry : null,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceContainerLow,
                  fixedSize: const Size(36, 36),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ),
          if (state.isLoading && location == null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Vehicle status: ${location.status.name}',
                          style: textTheme.titleSmall?.copyWith(
                            color:
                                location.status == VehicleLocationStatus.online
                                    ? AppColors.primary
                                    : AppColors.error,
                          ),
                        ),
                      ),
                      TrackLineStatusPill(
                        label: location.status.name,
                        tone: location.status == VehicleLocationStatus.online
                            ? TrackLineTone.live
                            : TrackLineTone.error,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (!hasCoordinates)
                    Text(
                      'No GPS location is available yet.',
                      style: textTheme.bodySmall,
                    )
                  else ...[
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        if (location.speed != null)
                          Text(
                            'Speed: ${location.speed!.toStringAsFixed(1)} km/h',
                            style: AppTheme.telemetryStyle(fontSize: 13),
                          ),
                        Text(
                          'GPS time: ${_formatLocalTime(context, location.timestamp)}',
                          style: AppTheme.telemetryStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (location.status == VehicleLocationStatus.offline) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Showing the last GPS fix reported by the server.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ],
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
              style: textTheme.bodySmall?.copyWith(color: AppColors.error),
            ),
          ],
        ],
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
