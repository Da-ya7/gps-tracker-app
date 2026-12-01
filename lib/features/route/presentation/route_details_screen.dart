import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../application/route_providers.dart';
import '../data/assigned_route.dart';

class RouteDetailsScreen extends ConsumerWidget {
  const RouteDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeState = ref.watch(assignedRouteProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to dashboard',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/session');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Assigned route details'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: routeState.when(
              loading: () => const _RouteLoading(),
              error: (error, stackTrace) => _RouteError(
                message: error is ApiException
                    ? error.message
                    : 'Could not load route details. Please try again.',
                onRetry: () => ref.invalidate(assignedRouteProvider),
              ),
              data: (route) => route == null
                  ? const _NoRoute()
                  : _RouteContent(route: route),
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteLoading extends StatelessWidget {
  const _RouteLoading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading assigned route',
      child: const Center(child: CircularProgressIndicator()),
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

class _NoRoute extends StatelessWidget {
  const _NoRoute();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.alt_route, size: 44),
            SizedBox(height: 16),
            Text(
              'No route is currently assigned to your account.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteContent extends StatelessWidget {
  const _RouteContent({required this.route});

  final AssignedRoute route;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(route.name, style: textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text('Route ID ${route.id}', style: textTheme.bodyMedium),
                if (route.description != null &&
                    route.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(route.description!),
                ],
                const Divider(height: 28),
                _PlaceRow(
                  icon: Icons.trip_origin,
                  label: 'Starting location',
                  value: route.startName,
                ),
                const SizedBox(height: 14),
                _PlaceRow(
                  icon: Icons.place_outlined,
                  label: 'Destination',
                  value: route.endName,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Route points', style: textTheme.titleLarge),
        const SizedBox(height: 12),
        if (route.points.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No route points are available for this route.'),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: List.generate(
                  route.points.length,
                  (index) => _RoutePointTile(
                    point: route.points[index],
                    isLast: index == route.points.length - 1,
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => context.push('/route-map'),
          icon: const Icon(Icons.map_outlined),
          label: const Text('View on map'),
        ),
        const SizedBox(height: 20),
        Text(
          'Coordinates are shown as returned by the route service.',
          style: textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(value, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoutePointTile extends StatelessWidget {
  const _RoutePointTile({
    required this.point,
    required this.isLast,
  });

  final AssignedRoutePoint point;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                child: Text('${point.seq}'),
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
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 4,
                bottom: isLast ? 0 : 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Point ${point.seq}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text('Latitude: ${point.lat}'),
                  Text('Longitude: ${point.lng}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
