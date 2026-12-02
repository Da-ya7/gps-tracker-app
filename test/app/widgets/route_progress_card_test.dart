import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/app/widgets/route_progress_card.dart';
import 'package:gps_tracker_app/features/tracking/data/vehicle_location.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders normal route progress, remaining distance, and ETA',
      (tester) async {
    final etaAt = DateTime.utc(2026, 12, 2, 6, 44, 10);

    await tester.pumpWidget(
      _wrapCard(
        RouteProgressCard(
          routeProgress: RouteProgress(
            percent: 62.4,
            distanceTotalKm: 14.82,
            distanceTravelledKm: 9.25,
            distanceRemainingKm: 5.57,
            avgSpeedKmh: 28.4,
            etaSeconds: 480,
            etaAt: etaAt,
            offRoute: false,
            distanceFromRouteM: 18.2,
            arrived: false,
          ),
          status: VehicleLocationStatus.online,
          routeName: 'OMR Express Corridor',
          startName: 'Pallikaranai',
          endName: 'Tharamani',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('62%'), findsOneWidget);
    expect(find.text('5.6 km left'), findsOneWidget);
    expect(find.text('ETA 8 min'), findsOneWidget);
    expect(find.textContaining('Arrives '), findsOneWidget);
    expect(find.byIcon(Icons.directions_bus_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'Route progress 62 percent, 5\.6 kilometres remaining, arrives in 8 minutes',
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test('formats ETA durations for seconds, minutes, and hours', () {
    expect(RouteProgressCard.formatEtaDuration(42), '< 1 min');
    expect(RouteProgressCard.formatEtaDuration(480), '8 min');
    expect(RouteProgressCard.formatEtaDuration(4320), '1 h 12 min');
    expect(RouteProgressCard.formatEtaDuration(3600), '1 h');
  });

  testWidgets('renders arrived state at 100% with check icon', (tester) async {
    await tester.pumpWidget(
      _wrapCard(
        const RouteProgressCard(
          routeProgress: RouteProgress(
            percent: 98.0,
            distanceRemainingKm: 0.0,
            etaSeconds: 0,
            arrived: true,
            offRoute: false,
          ),
          status: VehicleLocationStatus.online,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Arrived at destination'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.textContaining('ETA'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders off-route warning banner and hides ETA', (tester) async {
    await tester.pumpWidget(
      _wrapCard(
        RouteProgressCard(
          routeProgress: RouteProgress(
            percent: 45.0,
            distanceRemainingKm: 7.4,
            etaSeconds: 900,
            etaAt: DateTime.utc(2026, 12, 2, 7, 0),
            offRoute: true,
            distanceFromRouteM: 230.4,
            arrived: false,
          ),
          status: VehicleLocationStatus.online,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Off route \u00b7 230 m from planned path'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.textContaining('ETA'), findsNothing);
    expect(find.textContaining('Arrives'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders stopped message when etaSeconds is null',
      (tester) async {
    await tester.pumpWidget(
      _wrapCard(
        const RouteProgressCard(
          routeProgress: RouteProgress(
            percent: 34.0,
            distanceRemainingKm: 9.1,
            etaSeconds: null,
            offRoute: false,
            arrived: false,
          ),
          status: VehicleLocationStatus.online,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('ETA unavailable \u00b7 vehicle stopped'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.pause_circle_outline_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides cleanly when routeProgress is null, stopped, or offline',
      (tester) async {
    await tester.pumpWidget(
      _wrapCard(
        const RouteProgressCard(
          routeProgress: null,
          status: VehicleLocationStatus.online,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Container), findsNothing);

    await tester.pumpWidget(
      _wrapCard(
        const RouteProgressCard(
          routeProgress: RouteProgress(percent: 50),
          isTracking: false,
          status: VehicleLocationStatus.online,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Container), findsNothing);

    await tester.pumpWidget(
      _wrapCard(
        const RouteProgressCard(
          routeProgress: RouteProgress(percent: 50),
          isTracking: true,
          status: VehicleLocationStatus.offline,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Container), findsNothing);
  });

  testWidgets('preserves last progress during loading refresh without flashing',
      (tester) async {
    await tester.pumpWidget(
      _wrapCard(
        const RouteProgressCard(
          routeProgress: RouteProgress(
            percent: 62.4,
            distanceRemainingKm: 5.57,
            etaSeconds: 480,
          ),
          status: VehicleLocationStatus.online,
          isLoading: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('62%'), findsOneWidget);

    await tester.pumpWidget(
      _wrapCard(
        const RouteProgressCard(
          routeProgress: null,
          status: VehicleLocationStatus.online,
          isLoading: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('62%'), findsOneWidget);
    expect(find.text('5.6 km left'), findsOneWidget);
  });

  testWidgets(
      'renders cleanly at textScale 1.5 across 360, 390, 768, and 1440 widths with reduced motion',
      (tester) async {
    for (final width in const [360.0, 390.0, 768.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(1.5),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: RouteProgressCard(
                  routeProgress: RouteProgress(
                    percent: 62.4,
                    distanceRemainingKm: 5.57,
                    etaSeconds: 4320,
                    etaAt: DateTime.utc(2026, 12, 2, 6, 44, 10),
                    offRoute: false,
                    arrived: false,
                  ),
                  status: VehicleLocationStatus.online,
                  routeName: 'Pallikaranai -> Tharamani Express Corridor',
                  startName: 'Dr. Kamakshi Memorial Hospital, Pallikaranai',
                  endName: 'IIT Madras Research Park, Tharamani',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('62%'), findsOneWidget);
      expect(find.text('ETA 1 h 12 min'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrapCard(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}
