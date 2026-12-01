import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/data/current_user.dart';
import '../../features/dashboard/application/dashboard_providers.dart';
import '../design/design.dart';
import 'trackline_components.dart';

/// Marks descendants as hosted inside [TrackLineShell] so nested screens avoid
/// rendering duplicate top app bars.
class TrackLineShellScope extends InheritedWidget {
  const TrackLineShellScope({
    super.key,
    required super.child,
  });

  static bool of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<TrackLineShellScope>() !=
        null;
  }

  @override
  bool updateShouldNotify(covariant TrackLineShellScope oldWidget) => false;
}

class _NavDestinationSpec {
  const _NavDestinationSpec({
    required this.label,
    required this.route,
    required this.icon,
    required this.selectedIcon,
    required this.semanticsLabel,
  });

  final String label;
  final String route;
  final IconData icon;
  final IconData selectedIcon;
  final String semanticsLabel;
}

const List<_NavDestinationSpec> _destinations = [
  _NavDestinationSpec(
    label: 'Live',
    route: '/session',
    icon: Icons.navigation_outlined,
    selectedIcon: Icons.navigation_rounded,
    semanticsLabel: 'Live tracking tab',
  ),
  _NavDestinationSpec(
    label: 'Route',
    route: '/route-details',
    icon: Icons.alt_route_outlined,
    selectedIcon: Icons.alt_route_rounded,
    semanticsLabel: 'Assigned route tab',
  ),
  _NavDestinationSpec(
    label: 'History',
    route: '/gps-history',
    icon: Icons.history_outlined,
    selectedIcon: Icons.history_rounded,
    semanticsLabel: 'GPS history tab',
  ),
];

/// Persistent responsive shell wrapping authenticated TrackLine tabs.
///
/// Uses a bottom [NavigationBar] on widths < 900px and a left [NavigationRail]
/// on widths >= 900px.
class TrackLineShell extends ConsumerWidget {
  const TrackLineShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  int _selectedIndexForLocation(String location) {
    if (location.startsWith('/route-details') ||
        location.startsWith('/route-map')) {
      return 1;
    }
    if (location.startsWith('/gps-history')) {
      return 2;
    }
    return 0;
  }

  String _subtitleForIndex(int index) => switch (index) {
        0 => 'Live',
        1 => 'Route',
        2 => 'History',
        _ => 'Live',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final selectedIndex = _selectedIndexForLocation(location);
    final authState = ref.watch(authControllerProvider);
    final user = authState.currentUser;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final useRail = screenWidth >= AppSpacing.desktopBreakpoint;
    final extendRail = screenWidth >= 1200;

    return TrackLineShellScope(
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: useRail
            ? null
            : TrackLineAppBar(
                title: 'TrackLine',
                subtitle: _subtitleForIndex(selectedIndex),
                showBrandMark: true,
                trailing: _HeaderActions(
                  user: user,
                  onOpenAccount: () => _showAccountSheet(context, ref),
                ),
              ),
        body: Row(
          children: [
            if (useRail) ...[
              _DesktopSidebar(
                selectedIndex: selectedIndex,
                extended: extendRail,
                user: user,
                onSelect: (index) => context.go(_destinations[index].route),
                onOpenAccount: () => _showAccountSheet(context, ref),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: colors.divider,
              ),
            ],
            Expanded(
              child: Column(
                children: [
                  if (useRail)
                    TrackLineAppBar(
                      title: _destinations[selectedIndex].label,
                      subtitle: 'TrackLine Telematics',
                      trailing: _HeaderActions(
                        user: user,
                        onOpenAccount: () => _showAccountSheet(context, ref),
                      ),
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: useRail
            ? null
            : Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  border: Border(
                    top: BorderSide(color: colors.divider),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.shadowColor,
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) =>
                      context.go(_destinations[index].route),
                  destinations: [
                    for (final item in _destinations)
                      NavigationDestination(
                        icon: Icon(
                          item.icon,
                          semanticLabel: item.semanticsLabel,
                        ),
                        selectedIcon: Icon(
                          item.selectedIcon,
                          semanticLabel: item.semanticsLabel,
                        ),
                        label: item.label,
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  void _showAccountSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.of(context).surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      builder: (sheetContext) => _AccountSheetContent(
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.selectedIndex,
    required this.extended,
    required this.user,
    required this.onSelect,
    required this.onOpenAccount,
  });

  final int selectedIndex;
  final bool extended;
  final CurrentUser? user;
  final ValueChanged<int> onSelect;
  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (!extended) {
      return NavigationRail(
        extended: false,
        minWidth: 76,
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelect,
        labelType: NavigationRailLabelType.all,
        leading: const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: TrackLineBrandMark(size: 36),
        ),
        trailing: Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: IconButton(
                tooltip: 'Account & session',
                onPressed: onOpenAccount,
                icon: _UserAvatarBadge(user: user),
              ),
            ),
          ),
        ),
        destinations: [
          for (final item in _destinations)
            NavigationRailDestination(
              icon: Icon(item.icon, semanticLabel: item.semanticsLabel),
              selectedIcon:
                  Icon(item.selectedIcon, semanticLabel: item.semanticsLabel),
              label: Text(item.label),
            ),
        ],
      );
    }

    return Container(
      width: AppSpacing.desktopNavWidth,
      color: colors.surfaceContainerLowest,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              children: [
                const TrackLineBrandMark(size: 36),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TrackLine',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'TELEMATICS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelCaps(
                          context,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          for (var i = 0; i < _destinations.length; i++) ...[
            _SidebarNavItem(
              spec: _destinations[i],
              selected: i == selectedIndex,
              onTap: () => onSelect(i),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          const Spacer(),
          Material(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              onTap: onOpenAccount,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      _UserAvatarBadge(user: user),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              user?.name ?? 'Account',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              'Session',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final _NavDestinationSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: selected ? colors.liveTint : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(
                  selected ? spec.selectedIcon : spec.icon,
                  size: 22,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                  semanticLabel: spec.semanticsLabel,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    spec.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color:
                              selected ? colors.primary : colors.onSurfaceVariant,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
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

class _HeaderActions extends StatelessWidget {
  const _HeaderActions({
    required this.user,
    required this.onOpenAccount,
  });

  final CurrentUser? user;
  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const StatusBadge(
          label: 'Live',
          tone: StatusBadgeTone.live,
          semanticsLabel: 'TrackLine service live',
        ),
        const SizedBox(width: AppSpacing.xs),
        IconButton(
          tooltip: 'Account & session',
          onPressed: onOpenAccount,
          icon: _UserAvatarBadge(user: user),
        ),
      ],
    );
  }
}

class _UserAvatarBadge extends StatelessWidget {
  const _UserAvatarBadge({required this.user});

  final CurrentUser? user;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final initial = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim()[0].toUpperCase()
        : null;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: colors.primary,
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.primaryContainer.withValues(alpha: 0.35),
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: initial != null
          ? Text(
              initial,
              style: TextStyle(
                color: colors.onPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            )
          : Icon(
              Icons.person_outline_rounded,
              color: colors.onPrimary,
              size: 18,
              semanticLabel: 'User profile',
            ),
    );
  }
}

class _AccountSheetContent extends ConsumerWidget {
  const _AccountSheetContent({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final authState = ref.watch(authControllerProvider);
    final vehicleState = ref.watch(assignedVehicleProvider);
    final user = authState.currentUser;
    final isLoggingOut = authState.status.name == 'loggingOut';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _UserAvatarBadge(user: user),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Signed-in user',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (user != null)
                        Text(
                          user.email,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                const StatusBadge(label: 'Active', tone: StatusBadgeTone.live),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            vehicleState.maybeWhen(
              data: (vehicle) => vehicle == null
                  ? const SizedBox.shrink()
                  : TrackLineInsetPanel(
                      child: Row(
                        children: [
                          Icon(
                            Icons.directions_bus_rounded,
                            size: 20,
                            color: colors.primary,
                            semanticLabel: 'Assigned vehicle',
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  vehicle.code,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  'Plate ${vehicle.plate}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
              orElse: () => const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: AppSpacing.minTouchTarget,
              child: OutlinedButton.icon(
                onPressed: isLoggingOut
                    ? null
                    : () {
                        onClose();
                        unawaited(
                          ref.read(authControllerProvider.notifier).logout(),
                        );
                      },
                icon: Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: colors.error,
                  semanticLabel: 'Log out',
                ),
                label: Text(isLoggingOut ? 'Logging out' : 'Log out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
