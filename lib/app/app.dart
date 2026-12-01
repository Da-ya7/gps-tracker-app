import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/application/auth_controller.dart';
import 'router.dart';
import 'theme.dart';

class GpsTrackerApp extends ConsumerStatefulWidget {
  const GpsTrackerApp({super.key});

  @override
  ConsumerState<GpsTrackerApp> createState() => _GpsTrackerAppState();
}

class _GpsTrackerAppState extends ConsumerState<GpsTrackerApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(
          ref.read(authControllerProvider.notifier).restoreSession(),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TrackLine GPS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
