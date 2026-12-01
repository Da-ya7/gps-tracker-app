import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/application/auth_state.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/session_error_screen.dart';
import '../features/auth/presentation/session_loading_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/route/presentation/route_details_screen.dart';
import '../features/route/presentation/route_map_screen.dart';
import '../features/tracking/presentation/gps_history_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRouterRefresh();
  ref.listen(authControllerProvider, (previous, next) {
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
          return location == '/login' ? null : '/splash';
        case AuthStatus.unauthenticated:
          return location == '/login' ? null : '/login';
        case AuthStatus.authenticated:
          if (location == '/login' ||
              location == '/splash' ||
              location == '/session-error' ||
              location == '/') {
            return '/session';
          }
          return null;
        case AuthStatus.error:
          if (location == '/session-error' || location == '/login') {
            return null;
          }
          return '/session-error';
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
        path: '/session-error',
        builder: (context, state) => const SessionErrorScreen(),
      ),
      GoRoute(
        path: '/session',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/route-details',
        builder: (context, state) => const RouteDetailsScreen(),
      ),
      GoRoute(
        path: '/route-map',
        builder: (context, state) => const RouteMapScreen(),
      ),
      GoRoute(
        path: '/gps-history',
        builder: (context, state) => const GpsHistoryScreen(),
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
