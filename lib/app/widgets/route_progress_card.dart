import 'package:material_ui/material_ui.dart';

import '../../features/tracking/data/vehicle_location.dart';
import '../design/design.dart';

/// Displays live backend route progress, remaining distance, ETA, arrival
/// state, and off-route warning using TrackLine design tokens.
class RouteProgressCard extends StatefulWidget {
  const RouteProgressCard({
    super.key,
    required this.routeProgress,
    this.isTracking = true,
    this.status,
    this.isLoading = false,
    this.routeName,
    this.startName,
    this.endName,
    this.margin = EdgeInsets.zero,
  });

  final RouteProgress? routeProgress;
  final bool isTracking;
  final VehicleLocationStatus? status;
  final bool isLoading;
  final String? routeName;
  final String? startName;
  final String? endName;
  final EdgeInsetsGeometry margin;

  /// Formats [etaSeconds] as `< 1 min`, `8 min`, or `1 h 12 min`.
  static String formatEtaDuration(int etaSeconds) {
    final safeSeconds = etaSeconds < 0 ? 0 : etaSeconds;
    if (safeSeconds < 60) {
      return '< 1 min';
    }
    final totalMinutes = (safeSeconds / 60).round();
    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (minutes == 0) {
      return '$hours h';
    }
    return '$hours h $minutes min';
  }

  static String _formatEtaAccessibility(int etaSeconds) {
    final safeSeconds = etaSeconds < 0 ? 0 : etaSeconds;
    if (safeSeconds < 60) {
      return 'arrives in less than 1 minute';
    }
    final totalMinutes = (safeSeconds / 60).round();
    if (totalMinutes < 60) {
      return 'arrives in $totalMinutes '
          '${totalMinutes == 1 ? 'minute' : 'minutes'}';
    }
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    final hourUnit = hours == 1 ? 'hour' : 'hours';
    if (minutes == 0) {
      return 'arrives in $hours $hourUnit';
    }
    final minUnit = minutes == 1 ? 'minute' : 'minutes';
    return 'arrives in $hours $hourUnit $minutes $minUnit';
  }

  @override
  State<RouteProgressCard> createState() => _RouteProgressCardState();
}

class _RouteProgressCardState extends State<RouteProgressCard> {
  RouteProgress? _lastProgress;
  double _previousFraction = 0;

  @override
  void initState() {
    super.initState();
    _syncLastProgress();
  }

  @override
  void didUpdateWidget(covariant RouteProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFraction = _targetFractionFor(_lastProgress);
    _syncLastProgress();
    _previousFraction = oldFraction;
  }

  void _syncLastProgress() {
    if (!widget.isTracking || widget.status == VehicleLocationStatus.offline) {
      _lastProgress = null;
      return;
    }
    if (widget.routeProgress != null) {
      _lastProgress = widget.routeProgress;
    } else if (!widget.isLoading) {
      _lastProgress = null;
    }
  }

  double _targetFractionFor(RouteProgress? progress) {
    if (progress == null) return 0;
    if (progress.arrived == true) return 1.0;
    return ((progress.percent ?? 0) / 100.0).clamp(0.0, 1.0);
  }

  String _buildSemanticsLabel(
    RouteProgress progress,
    int displayPercent,
    String? arrivalClock,
  ) {
    final parts = <String>['Route progress $displayPercent percent'];

    if (progress.arrived == true) {
      parts.add('Arrived at destination');
    } else {
      if (progress.distanceRemainingKm != null) {
        final km = progress.distanceRemainingKm!.toStringAsFixed(1);
        parts.add('$km kilometres remaining');
      }
      if (progress.offRoute == true) {
        if (progress.distanceFromRouteM != null) {
          parts.add(
            'Off route, ${progress.distanceFromRouteM!.round()} metres from planned path',
          );
        } else {
          parts.add('Off route');
        }
      } else if (progress.etaSeconds != null) {
        parts.add(RouteProgressCard._formatEtaAccessibility(progress.etaSeconds!));
        if (arrivalClock != null) {
          parts.add('estimated arrival at $arrivalClock');
        }
      } else {
        parts.add('ETA unavailable, vehicle stopped');
      }
    }

    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final progress = _lastProgress;
    if (!widget.isTracking ||
        widget.status == VehicleLocationStatus.offline ||
        progress == null) {
      return const SizedBox.shrink();
    }

    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final isArrived = progress.arrived == true;
    final isOffRoute = !isArrived && progress.offRoute == true;
    final targetFraction = _targetFractionFor(progress);
    final displayPercent = isArrived
        ? 100
        : (progress.percent ?? 0).round().clamp(0, 100);

    final localizations = MaterialLocalizations.of(context);
    final arrivalClock = progress.etaAt != null
        ? localizations.formatTimeOfDay(
            TimeOfDay.fromDateTime(progress.etaAt!.toLocal()),
          )
        : null;

    final remainingLabel = progress.distanceRemainingKm != null
        ? '${progress.distanceRemainingKm!.toStringAsFixed(1)} km left'
        : null;

    final accentColor = isArrived
        ? colors.primary
        : isOffRoute
            ? colors.tertiary
            : colors.primaryContainer;

    final semanticsLabel = _buildSemanticsLabel(
      progress,
      displayPercent,
      arrivalClock,
    );

    return Padding(
      padding: widget.margin,
      child: Semantics(
        container: true,
        label: semanticsLabel,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(
                color: isOffRoute
                    ? colors.tertiary.withValues(alpha: 0.45)
                    : isArrived
                        ? colors.primary.withValues(alpha: 0.35)
                        : colors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeaderRow(
                  routeName: widget.routeName,
                  isArrived: isArrived,
                  isOffRoute: isOffRoute,
                  accentColor: accentColor,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          '$displayPercent%',
                          style: AppTypography.telemetry(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                            height: 1.05,
                          ),
                        ),
                        if (remainingLabel != null && !isArrived)
                          Text(
                            remainingLabel,
                            style: textTheme.titleSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    if (!isArrived && !isOffRoute)
                      _EtaPill(
                        etaSeconds: progress.etaSeconds,
                        arrivalClock: arrivalClock,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _AnimatedRouteProgressBar(
                  beginFraction: _previousFraction,
                  endFraction: targetFraction,
                  disableAnimations: disableAnimations,
                  fillColor: accentColor,
                  isArrived: isArrived,
                ),
                if (isArrived) ...[
                  const SizedBox(height: AppSpacing.md),
                  _StatusCalloutBanner(
                    icon: Icons.check_circle_rounded,
                    text: 'Arrived at destination',
                    foregroundColor: colors.primary,
                    backgroundColor: colors.liveTint,
                    borderColor: colors.primary.withValues(alpha: 0.25),
                  ),
                ] else if (isOffRoute) ...[
                  const SizedBox(height: AppSpacing.md),
                  _StatusCalloutBanner(
                    icon: Icons.warning_amber_rounded,
                    text: progress.distanceFromRouteM != null
                        ? 'Off route \u00b7 '
                            '${progress.distanceFromRouteM!.round()} m from planned path'
                        : 'Off route \u00b7 from planned path',
                    foregroundColor: colors.tertiary,
                    backgroundColor: colors.warningBg,
                    borderColor: colors.tertiary.withValues(alpha: 0.35),
                  ),
                ] else if (progress.etaSeconds == null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _StatusCalloutBanner(
                    icon: Icons.pause_circle_outline_rounded,
                    text: 'ETA unavailable \u00b7 vehicle stopped',
                    foregroundColor: colors.onSurfaceVariant,
                    backgroundColor: colors.surfaceContainerLowest,
                    borderColor: colors.border,
                  ),
                ],
                if (widget.startName != null || widget.endName != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _CorridorEndpoints(
                    startName: widget.startName,
                    endName: widget.endName,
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

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.routeName,
    required this.isArrived,
    required this.isOffRoute,
    required this.accentColor,
  });

  final String? routeName;
  final bool isArrived;
  final bool isOffRoute;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(
          isArrived
              ? Icons.flag_circle_rounded
              : isOffRoute
                  ? Icons.alt_route_rounded
                  : Icons.route_rounded,
          size: 18,
          color: accentColor,
          semanticLabel: 'Route progress',
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            routeName?.trim().isNotEmpty == true
                ? routeName!
                : 'Route Progress',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        StatusBadge(
          label: isArrived
              ? 'Arrived'
              : isOffRoute
                  ? 'Off Route'
                  : 'En Route',
          tone: isArrived
              ? StatusBadgeTone.live
              : isOffRoute
                  ? StatusBadgeTone.warning
                  : StatusBadgeTone.active,
        ),
      ],
    );
  }
}

class _EtaPill extends StatelessWidget {
  const _EtaPill({
    required this.etaSeconds,
    required this.arrivalClock,
  });

  final int? etaSeconds;
  final String? arrivalClock;

  @override
  Widget build(BuildContext context) {
    if (etaSeconds == null) {
      return const SizedBox.shrink();
    }

    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final etaText = 'ETA ${RouteProgressCard.formatEtaDuration(etaSeconds!)}';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.xs + 2,
        runSpacing: 2,
        children: [
          Icon(
            Icons.schedule_rounded,
            size: 14,
            color: colors.primary,
            semanticLabel: 'Estimated arrival time',
          ),
          Text(
            etaText,
            style: AppTypography.telemetry(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
          ),
          if (arrivalClock != null) ...[
            Text(
              '\u00b7',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Text(
              'Arrives $arrivalClock',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnimatedRouteProgressBar extends StatelessWidget {
  const _AnimatedRouteProgressBar({
    required this.beginFraction,
    required this.endFraction,
    required this.disableAnimations,
    required this.fillColor,
    required this.isArrived,
  });

  final double beginFraction;
  final double endFraction;
  final bool disableAnimations;
  final Color fillColor;
  final bool isArrived;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const barHeight = 8.0;
    const dotSize = 22.0;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: beginFraction, end: endFraction),
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, fraction, _) {
        final clamped = fraction.clamp(0.0, 1.0);
        return SizedBox(
          height: dotSize,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final trackWidth = constraints.maxWidth;
              final usableWidth =
                  trackWidth > dotSize ? trackWidth - dotSize : 0.0;
              final dotLeft = usableWidth * clamped;
              final fillWidth =
                  (trackWidth * clamped).clamp(barHeight, trackWidth);

              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: barHeight,
                    width: trackWidth,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  if (clamped > 0)
                    Container(
                      height: barHeight,
                      width: fillWidth,
                      decoration: BoxDecoration(
                        color: fillColor,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  Positioned(
                    left: dotLeft,
                    child: Container(
                      width: dotSize,
                      height: dotSize,
                      decoration: BoxDecoration(
                        color: fillColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.surfaceContainerLowest,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors.shadowColor,
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Icon(
                        isArrived
                            ? Icons.check_rounded
                            : Icons.directions_bus_rounded,
                        size: 12,
                        color: colors.onPrimary,
                        semanticLabel: isArrived
                            ? 'Arrived at destination'
                            : 'Current vehicle progress',
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _StatusCalloutBanner extends StatelessWidget {
  const _StatusCalloutBanner({
    required this.icon,
    required this.text,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final IconData icon;
  final String text;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: foregroundColor,
            semanticLabel: text,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CorridorEndpoints extends StatelessWidget {
  const _CorridorEndpoints({
    this.startName,
    this.endName,
  });

  final String? startName;
  final String? endName;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (startName != null)
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  startName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('Origin', style: textTheme.bodySmall),
            ],
          ),
        if (startName != null && endName != null)
          const SizedBox(height: AppSpacing.xs),
        if (endName != null)
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colors.secondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  endName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('Dest.', style: textTheme.bodySmall),
            ],
          ),
      ],
    );
  }
}
