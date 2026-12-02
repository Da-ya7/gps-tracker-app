import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/application/auth_state.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/session_error_screen.dart';
import '../features/auth/presentation/session_loading_screen.dart';
import '../features/auth/presentation/signup_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/route/application/route_providers.dart';
import '../features/route/presentation/choose_route_screen.dart';
import '../features/route/presentation/route_details_screen.dart';
import '../features/route/presentation/route_map_screen.dart';
import '../features/tracking/presentation/gps_history_screen.dart';
import 'widgets/trackline_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRouterRefresh();
  final shellNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'trackLineShellNavigator',
  );
  ref.listen(authControllerProvider, (previous, next) {
    refreshNotifier.refresh();
  });
  ref.listen(assignmentStatusProvider, (previous, next) {
    refreshNotifier.refresh();
  });

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, routeState) {
      final authState = ref.read(authControllerProvider);
      final location = routeState.matchedLocation;

      switch (authState.status) {
        case AuthStatus.initializing:
        case AuthStatus.loggingOut:
          return location == '/splash' ? null : '/splash';
        case AuthStatus.authenticating:
          return (location == '/login' || location == '/signup')
              ? null
              : '/splash';
        case AuthStatus.unauthenticated:
          return (location == '/login' || location == '/signup')
              ? null
              : '/login';
        case AuthStatus.error:
          if (location == '/session-error' ||
              location == '/login' ||
              location == '/signup') {
            return null;
          }
          return '/session-error';
        case AuthStatus.authenticated:
          final assignmentState = ref.read(assignmentStatusProvider);
          if (assignmentState.isLoading) {
            return location == '/splash' ? null : '/splash';
          }
          if (assignmentState.hasError) {
            return location == '/session-error' ? null : '/session-error';
          }

          final hasAssignment = assignmentState.value ?? false;
          if (!hasAssignment) {
            return location == '/choose-route' ? null : '/choose-route';
          }

          if (location == '/login' ||
              location == '/signup' ||
              location == '/choose-route' ||
              location == '/splash' ||
              location == '/session-error' ||
              location == '/') {
            return '/session';
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SessionLoadingScreen(),
      ),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SessionLoadingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/choose-route',
        builder: (context, state) => const ChooseRouteScreen(),
      ),
      GoRoute(
        path: '/session-error',
        builder: (context, state) => const SessionErrorScreen(),
      ),
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => TrackLineShell(
          location: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/session',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/route-details',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const RouteDetailsScreen(),
            ),
          ),
          GoRoute(
            path: '/route-map',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const RouteMapScreen(),
            ),
          ),
          GoRoute(
            path: '/gps-history',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const GpsHistoryScreen(),
            ),
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });
  return router;
});

class _AuthRouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}
