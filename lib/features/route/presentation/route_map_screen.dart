import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/errors/api_exception.dart';
import '../application/route_map_data.dart';
import '../application/route_providers.dart';
import '../data/assigned_route.dart';
import '../../tracking/application/vehicle_tracking_provider.dart';
import '../../tracking/data/vehicle_location.dart';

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
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to route details',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/route-details');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Assigned route map'),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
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
        child: Text(
          'No route is currently assigned to your account.',
          textAlign: TextAlign.center,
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
        child: Text(
          'This route has no valid coordinates to display.',
          textAlign: TextAlign.center,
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
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.route.name, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('${widget.route.startName} to ${widget.route.endName}'),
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
                          padding: const EdgeInsets.all(48),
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
                          color: colors.primary,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: widget.mapData.points
                        .map((point) => _buildMarker(point, colors))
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
                top: 16,
                right: 16,
                child: FloatingActionButton.small(
                  heroTag: 'recenter-vehicle',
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
                  child: const Icon(Icons.my_location),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Marker _buildVehicleMarker(VehicleLocation location) {
    return Marker(
      key: const ValueKey('current-vehicle-location'),
      point: LatLng(location.latitude!, location.longitude!),
      width: 52,
      height: 52,
      child: const Tooltip(
        message: 'Current vehicle location',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
            border: Border.fromBorderSide(
              BorderSide(color: Colors.white, width: 3),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.directions_bus,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  Marker _buildMarker(RouteMapPoint point, ColorScheme colors) {
    final color = switch (point.kind) {
      RouteMapPointKind.start => Colors.green.shade700,
      RouteMapPointKind.stop => colors.primary,
      RouteMapPointKind.destination => Colors.red.shade700,
    };

    return Marker(
      point: point.location,
      width: 44,
      height: 44,
      child: Tooltip(
        message: point.label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: point.kind == RouteMapPointKind.stop
                ? Text(
                    '${point.sequence}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : const Icon(
                    Icons.flag,
                    color: Colors.white,
                    size: 20,
                  ),
          ),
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
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    state.isTracking
                        ? 'Live tracking active'
                        : 'Tracking stopped',
                    style: textTheme.titleSmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: onToggleTracking,
                  icon: Icon(
                    state.isTracking ? Icons.pause : Icons.play_arrow,
                  ),
                  label: Text(state.isTracking ? 'Stop' : 'Start'),
                ),
                IconButton(
                  tooltip: 'Retry location update',
                  onPressed: state.isTracking ? onRetry : null,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (state.isLoading && location == null)
              const LinearProgressIndicator(),
            if (location == null)
              const Text('Waiting for the first GPS response.')
            else ...[
              Text(
                'Vehicle status: ${location.status.name}',
                style: textTheme.bodyMedium?.copyWith(
                  color: location.status == VehicleLocationStatus.online
                      ? colors.primary
                      : colors.error,
                ),
              ),
              if (!hasCoordinates)
                const Text('No GPS location is available yet.')
              else ...[
                if (location.speed != null)
                  Text('Speed: ${location.speed!.toStringAsFixed(1)} km/h'),
                Text(
                  'GPS time: ${_formatLocalTime(context, location.timestamp)}',
                ),
                if (location.status == VehicleLocationStatus.offline)
                  const Text(
                      'Showing the last GPS fix reported by the server.'),
              ],
            ],
            Text(
              state.lastSuccessfulUpdateAt == null
                  ? 'No successful update yet.'
                  : 'Last checked: '
                      '${_formatLocalTime(context, state.lastSuccessfulUpdateAt)}',
              style: textTheme.bodySmall,
            ),
            if (state.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  state.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(color: colors.error),
                ),
              ),
          ],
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
