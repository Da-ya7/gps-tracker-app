import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/app.dart';

void main() {
  Future<void> enterValidForm(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('email-field')),
      'driver@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('password-field')),
      'example-password',
    );
  }

  Future<void> tapLogin(WidgetTester tester) async {
    final button = find.byKey(const Key('login-button'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  Future<void> pumpLoginApp(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: GpsTrackerApp()),
    );
  }

  testWidgets('login screen renders its branding and welcome message',
      (tester) async {
    await pumpLoginApp(tester);

    expect(find.text('GPS Vehicle Tracker'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(
      find.text('Sign in to continue to your vehicle tracking account.'),
      findsOneWidget,
    );
  });

  testWidgets('email field is visible', (tester) async {
    await pumpLoginApp(tester);

    expect(find.byKey(const Key('email-field')), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
  });

  testWidgets('password field is visible and obscured by default',
      (tester) async {
    await pumpLoginApp(tester);

    final field = tester.widget<TextFormField>(
      find.byKey(const Key('password-field')),
    );
    expect(find.text('Password'), findsOneWidget);
    expect(field.obscureText, isTrue);
  });

  testWidgets('password visibility toggle reveals and hides the password',
      (tester) async {
    await pumpLoginApp(tester);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('password-field')))
          .obscureText,
      isFalse,
    );

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('password-field')))
          .obscureText,
      isTrue,
    );
  });

  testWidgets('empty email shows a required-field validation message',
      (tester) async {
    await pumpLoginApp(tester);

    await tapLogin(tester);

    expect(find.text('Please enter your email.'), findsOneWidget);
  });

  testWidgets('invalid email shows a format validation message',
      (tester) async {
    await pumpLoginApp(tester);
    await tester.enterText(
      find.byKey(const Key('email-field')),
      'not-an-email',
    );

    await tapLogin(tester);

    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('empty password shows a required-field validation message',
      (tester) async {
    await pumpLoginApp(tester);
    await tester.enterText(
      find.byKey(const Key('email-field')),
      'driver@example.com',
    );

    await tapLogin(tester);

    expect(find.text('Please enter your password.'), findsOneWidget);
  });

  testWidgets('submission only shows the Phase 3 notice, not success',
      (tester) async {
    await pumpLoginApp(tester);
    await enterValidForm(tester);

    await tapLogin(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Logged in successfully'), findsNothing);

    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.text('Backend authentication will be connected in Phase 3.'),
      findsOneWidget,
    );
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Logged in successfully'), findsNothing);
  });

  testWidgets('login button is disabled while submission is loading',
      (tester) async {
    await pumpLoginApp(tester);
    await enterValidForm(tester);

    await tapLogin(tester);

    final button = tester.widget<FilledButton>(
      find.byKey(const Key('login-button')),
    );
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
