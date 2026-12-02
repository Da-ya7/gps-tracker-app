import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../../../app/widgets/trackline_components.dart';
import '../../../core/errors/api_exception.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../application/route_providers.dart';
import '../data/route_summary.dart';

class ChooseRouteScreen extends ConsumerStatefulWidget {
  const ChooseRouteScreen({super.key});

  @override
  ConsumerState<ChooseRouteScreen> createState() => _ChooseRouteScreenState();
}

class _ChooseRouteScreenState extends ConsumerState<ChooseRouteScreen> {
  int? _selectedRouteId;
  bool _isSubmitting = false;
  int? _noVehicleRouteId;
  String? _submitError;

  Future<void> _continueWithSelectedRoute() async {
    final routeId = _selectedRouteId;
    if (routeId == null || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _noVehicleRouteId = null;
      _submitError = null;
    });

    try {
      await ref.read(routeRepositoryProvider).selectRoute(routeId);
      if (!mounted) return;
      ref.read(assignmentStatusProvider.notifier).markAssigned();
      context.go('/session');
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.statusCode == 409) {
        if (exception.message == 'Route already selected') {
          ref.read(assignmentStatusProvider.notifier).markAssigned();
          context.go('/session');
          return;
        }
        setState(() {
          _isSubmitting = false;
          _noVehicleRouteId = routeId;
        });
        return;
      }
      setState(() {
        _isSubmitting = false;
        _submitError = exception.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Could not select this route. Please try again.';
      });
    }
  }

  void _selectRouteCard(int routeId) {
    if (_isSubmitting) return;
    setState(() {
      _selectedRouteId = routeId;
      _submitError = null;
      if (_noVehicleRouteId != routeId) {
        _noVehicleRouteId = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final routesState = ref.watch(availableRoutesProvider);
    final authState = ref.watch(authControllerProvider);
    final isLoggingOut = authState.status == AuthStatus.loggingOut;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: TrackLineAppBar(
          title: 'TrackLine',
          subtitle: 'Route Setup',
          showBrandMark: true,
          trailing: TextButton.icon(
            key: const Key('choose-route-logout-button'),
            onPressed: isLoggingOut
                ? null
                : () => unawaited(
                      ref.read(authControllerProvider.notifier).logout(),
                    ),
            icon: Icon(
              Icons.logout_rounded,
              size: 18,
              color: colors.error,
              semanticLabel: 'Log out',
            ),
            label: Text(
              isLoggingOut ? 'Logging out' : 'Log out',
              style: TextStyle(color: colors.error),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: routesState.when(
                      loading: () => _RoutesLoading(textTheme: textTheme),
                      error: (error, _) => ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          _ChooseRouteHeader(textTheme: textTheme),
                          const SizedBox(height: AppSpacing.xl),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: ErrorState(
                                message: error is ApiException
                                    ? error.message
                                    : 'Could not load available routes. Please try again.',
                                onRetry: () =>
                                    ref.invalidate(availableRoutesProvider),
                              ),
                            ),
                          ),
                        ],
                      ),
                      data: (routes) {
                        if (routes.isEmpty) {
                          return ListView(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            children: [
                              _ChooseRouteHeader(textTheme: textTheme),
                              const SizedBox(height: AppSpacing.xl),
                              Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 440),
                                  child: EmptyState(
                                    icon: Icons.alt_route_rounded,
                                    title: 'No routes available',
                                    message:
                                        'No routes available. Contact support',
                                    actionLabel: 'Refresh',
                                    onAction: () =>
                                        ref.invalidate(availableRoutesProvider),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }

                        return LayoutBuilder(
                          builder: (context, constraints) {
                            final isDesktop = constraints.maxWidth >=
                                AppSpacing.desktopBreakpoint;
                            return ListView(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.xl,
                                AppSpacing.lg,
                                AppSpacing.xl,
                              ),
                              children: [
                                _ChooseRouteHeader(textTheme: textTheme),
                                const SizedBox(height: AppSpacing.xl),
                                if (isDesktop)
                                  _DesktopRoutesGrid(
                                    routes: routes,
                                    selectedRouteId: _selectedRouteId,
                                    noVehicleRouteId: _noVehicleRouteId,
                                    onSelect: _selectRouteCard,
                                  )
                                else
                                  for (var i = 0; i < routes.length; i++) ...[
                                    _RouteChoiceCard(
                                      route: routes[i],
                                      selected:
                                          _selectedRouteId == routes[i].id,
                                      noVehicleMessage:
                                          _noVehicleRouteId == routes[i].id
                                              ? 'No vehicle available for this route yet'
                                              : null,
                                      onTap: () =>
                                          _selectRouteCard(routes[i].id),
                                    ),
                                    if (i < routes.length - 1)
                                      const SizedBox(height: AppSpacing.md),
                                  ],
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                  _StickyContinueFooter(
                    enabled: _selectedRouteId != null &&
                        !_isSubmitting &&
                        routesState.hasValue &&
                        (routesState.value?.isNotEmpty ?? false),
                    isSubmitting: _isSubmitting,
                    errorMessage: _submitError,
                    onContinue: _continueWithSelectedRoute,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChooseRouteHeader extends StatelessWidget {
  const _ChooseRouteHeader({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StatusBadge(
          label: 'Route Assignment',
          tone: StatusBadgeTone.active,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Choose your route', style: textTheme.headlineLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(
          "You'll track the bus that serves it.",
          style: textTheme.bodyLarge,
        ),
      ],
    );
  }
}

class _RoutesLoading extends StatelessWidget {
  const _RoutesLoading({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading available routes',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _ChooseRouteHeader(textTheme: textTheme),
          const SizedBox(height: AppSpacing.xl),
          const AppSkeleton(height: 128, borderRadius: AppRadius.xl),
          const SizedBox(height: AppSpacing.md),
          const AppSkeleton(height: 128, borderRadius: AppRadius.xl),
          const SizedBox(height: AppSpacing.md),
          const AppSkeleton(height: 128, borderRadius: AppRadius.xl),
        ],
      ),
    );
  }
}

class _DesktopRoutesGrid extends StatelessWidget {
  const _DesktopRoutesGrid({
    required this.routes,
    required this.selectedRouteId,
    required this.noVehicleRouteId,
    required this.onSelect,
  });

  final List<RouteSummary> routes;
  final int? selectedRouteId;
  final int? noVehicleRouteId;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < routes.length; i += 2) {
      final left = routes[i];
      final right = i + 1 < routes.length ? routes[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _RouteChoiceCard(
                  route: left,
                  selected: selectedRouteId == left.id,
                  noVehicleMessage: noVehicleRouteId == left.id
                      ? 'No vehicle available for this route yet'
                      : null,
                  onTap: () => onSelect(left.id),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: right != null
                    ? _RouteChoiceCard(
                        route: right,
                        selected: selectedRouteId == right.id,
                        noVehicleMessage: noVehicleRouteId == right.id
                            ? 'No vehicle available for this route yet'
                            : null,
                        onTap: () => onSelect(right.id),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < routes.length) {
        rows.add(const SizedBox(height: AppSpacing.lg));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _RouteChoiceCard extends StatelessWidget {
  const _RouteChoiceCard({
    required this.route,
    required this.selected,
    required this.noVehicleMessage,
    required this.onTap,
  });

  final RouteSummary route;
  final bool selected;
  final String? noVehicleMessage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hasCorridor =
        route.startName.isNotEmpty || route.endName.isNotEmpty;
    final corridorText = route.startName.isNotEmpty && route.endName.isNotEmpty
        ? '${route.startName} \u2192 ${route.endName}'
        : route.startName.isNotEmpty
            ? route.startName
            : route.endName;
    final stopsText =
        '${route.pointCount} ${route.pointCount == 1 ? 'stop' : 'stops'}';
    final busesText =
        '${route.vehicleCount} ${route.vehicleCount == 1 ? 'bus' : 'buses'}';

    return Semantics(
      button: true,
      selected: selected,
      label: '${route.name}, $corridorText, $stopsText, $busesText',
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? colors.primaryContainer.withValues(alpha: 0.16)
                    : colors.shadowColor,
                blurRadius: selected ? 18 : 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: selected ? colors.liveTint : colors.surfaceContainerLowest,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              side: BorderSide(
                color: noVehicleMessage != null
                    ? colors.tertiary
                    : selected
                        ? colors.primaryContainer
                        : colors.border,
                width: selected || noVehicleMessage != null ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('route-card-${route.id}'),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                route.name,
                                style: textTheme.titleLarge,
                              ),
                              if (hasCorridor) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  corridorText,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        _SelectionRadioIndicator(selected: selected),
                      ],
                    ),
                    if (route.description != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        route.description!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            '$stopsText \u00b7 $busesText',
                            style: AppTypography.telemetry(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (noVehicleMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: colors.warningBg,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: colors.tertiary.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.directions_bus_outlined,
                              size: 18,
                              color: colors.tertiary,
                              semanticLabel: noVehicleMessage,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                noVehicleMessage!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.tertiary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionRadioIndicator extends StatelessWidget {
  const _SelectionRadioIndicator({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? colors.primaryContainer : colors.outlineVariant,
          width: 2,
        ),
      ),
      child: selected
          ? Icon(
              Icons.check_rounded,
              size: 16,
              color: colors.onPrimary,
              semanticLabel: 'Selected route',
            )
          : null,
    );
  }
}

class _StickyContinueFooter extends StatelessWidget {
  const _StickyContinueFooter({
    required this.enabled,
    required this.isSubmitting,
    required this.errorMessage,
    required this.onContinue,
  });

  final bool enabled;
  final bool isSubmitting;
  final String? errorMessage;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: colors.divider)),
        boxShadow: [
          BoxShadow(
            color: colors.shadowColor,
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null) ...[
            ErrorState(message: errorMessage!),
            const SizedBox(height: AppSpacing.md),
          ],
          SizedBox(
            height: 52,
            child: FilledButton(
              key: const Key('choose-route-continue-button'),
              onPressed: enabled ? onContinue : null,
              child: isSubmitting
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: colors.onPrimaryContainer,
                            semanticsLabel: 'Assigning route',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        const Text('Assigning route...'),
                      ],
                    )
                  : const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }
}
