import 'package:flutter/material.dart';

import 'router.dart';
import 'theme.dart';

class GpsTrackerApp extends StatelessWidget {
  const GpsTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'GPS Vehicle Tracker',
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
