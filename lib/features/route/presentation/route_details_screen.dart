import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/trackline_components.dart';
import '../../../core/errors/api_exception.dart';
import '../application/route_providers.dart';
import '../data/assigned_route.dart';

class RouteDetailsScreen extends ConsumerWidget {
  const RouteDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeState = ref.watch(assignedRouteProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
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

class _NoRoute extends StatelessWidget {
  const _NoRoute();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const TrackLineCard(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.surfaceContainerLow,
                  child: Icon(
                    Icons.alt_route_rounded,
                    size: 28,
                    color: AppColors.outline,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'No route is currently assigned to your account.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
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
    final hasDescription =
        route.description != null && route.description!.trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        TrackLineCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(route.name, style: textTheme.headlineMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Route ID ${route.id}',
                          style: AppTheme.telemetryStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const TrackLineStatusPill(
                    label: 'Assigned',
                    tone: TrackLineTone.live,
                  ),
                ],
              ),
              if (hasDescription) ...[
                const SizedBox(height: 14),
                TrackLineInsetPanel(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    route.description!,
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TrackLineInsetPanel(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _PlaceRow(
                      dotColor: AppColors.primary,
                      icon: Icons.trip_origin_rounded,
                      label: 'Starting location',
                      value: route.startName,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 15),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 2,
                          height: 16,
                          color: AppColors.outlineVariant,
                        ),
                      ),
                    ),
                    _PlaceRow(
                      dotColor: AppColors.secondary,
                      icon: Icons.flag_rounded,
                      label: 'Destination',
                      value: route.endName,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text('Route points', style: textTheme.titleLarge),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${route.points.length} ${route.points.length == 1 ? 'Point' : 'Points'}',
                style: AppTheme.telemetryStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (route.points.isEmpty)
          const TrackLineCard(
            padding: EdgeInsets.all(20),
            child: Text('No route points are available for this route.'),
          )
        else
          TrackLineCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: List.generate(
                route.points.length,
                (index) => _RoutePointTile(
                  point: route.points[index],
                  isFirst: index == 0,
                  isLast: index == route.points.length - 1,
                ),
              ),
            ),
          ),
        const SizedBox(height: 18),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: () => context.push('/route-map'),
            icon: const Icon(Icons.map_outlined, size: 20),
            label: const Text('View on map'),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Coordinates are shown as returned by the route service.',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.dotColor,
    required this.icon,
    required this.label,
    required this.value,
  });

  final Color dotColor;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 17, color: dotColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(value, style: textTheme.titleMedium),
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
    required this.isFirst,
    required this.isLast,
  });

  final AssignedRoutePoint point;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nodeColor = isFirst
        ? AppColors.primary
        : isLast
            ? AppColors.inverseSurface
            : AppColors.secondary;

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
                    color: AppColors.surfaceContainerLowest,
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '${point.seq}',
                  style: AppTheme.telemetryStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst
                        ? AppColors.primary.withValues(alpha: 0.45)
                        : AppColors.surfaceContainerHighest,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: TrackLineInsetPanel(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Point ${point.seq}',
                          style: textTheme.titleSmall,
                        ),
                        const Spacer(),
                        if (isFirst)
                          const TrackLineStatusPill(
                            label: 'Start',
                            tone: TrackLineTone.live,
                            showDot: false,
                          )
                        else if (isLast)
                          const TrackLineStatusPill(
                            label: 'End',
                            tone: TrackLineTone.neutral,
                            showDot: false,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: AppTheme.telemetryStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}
