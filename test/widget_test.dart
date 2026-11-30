import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gps_tracker_app/app/app.dart';

void main() {
  testWidgets('home screen shows the welcome and tracking placeholder',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: GpsTrackerApp()),
    );

    expect(find.text('GPS Vehicle Tracker'), findsOneWidget);
    expect(find.text('Welcome to your\nvehicle tracker'), findsOneWidget);
    expect(find.text('Tracking is coming soon'), findsOneWidget);
  });
}
