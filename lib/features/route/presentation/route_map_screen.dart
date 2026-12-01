import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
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
  late final TileProvider _tileProvider =
      widget.tileProvider ?? NetworkTileProvider();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final locations = widget.mapData.points
        .map((point) => point.location)
        .toList(growable: false);
    final hasDistinctLocations =
        locations.length > 1 && locations.any((point) => point != locations[0]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.route.name, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('${widget.route.startName} to ${widget.route.endName}'),
            ],
          ),
        ),
        Expanded(
          child: FlutterMap(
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
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
              const SimpleAttributionWidget(
                source: Text('OpenStreetMap contributors'),
                alignment: Alignment.bottomRight,
              ),
            ],
          ),
        ),
      ],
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
