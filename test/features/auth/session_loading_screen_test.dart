import 'package:gps_tracker_app/app/theme.dart';
import 'package:gps_tracker_app/app/widgets/trackline_components.dart';
import 'package:gps_tracker_app/features/auth/presentation/session_loading_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('session loading screen centers all content horizontally',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SessionLoadingScreen(),
      ),
    );

    const expectedCenterX = 206.0;
    const expectedCenterY = 457.5;

    for (final finder in [
      find.byType(TrackLineBrandMark),
      find.text('GPS Vehicle Tracker'),
      find.byType(CircularProgressIndicator),
    ]) {
      final centerX = tester.getCenter(finder).dx;
      expect(
        centerX,
        moreOrLessEquals(expectedCenterX, epsilon: 0.5),
        reason: 'Expected $finder to be horizontally centered',
      );
    }

    final columnFinder = find.byType(Column).first;
    expect(
      tester.getCenter(columnFinder).dy,
      moreOrLessEquals(expectedCenterY, epsilon: 1.0),
    );
  });
}
