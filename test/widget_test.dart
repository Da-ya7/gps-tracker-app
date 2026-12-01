import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/app/app.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/data/auth_repository.dart';
import 'package:gps_tracker_app/features/auth/data/login_response.dart';

import 'helpers/auth_test_harness.dart';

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

  Future<void> pumpLoginApp(
    WidgetTester tester, {
    AuthRepository? repository,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
          if (repository != null)
            authRepositoryProvider.overrideWithValue(repository),
        ],
        child: const GpsTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('login screen renders its branding and welcome message',
      (tester) async {
    await pumpLoginApp(tester);

    expect(find.text('TrackLine'), findsOneWidget);
    expect(find.textContaining('Know where your bus is.'), findsOneWidget);
    expect(
      find.text(
        'Sign in to access your assigned live route and real-time vehicle telemetry.',
      ),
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

    final passwordTextField = find.descendant(
      of: find.byKey(const Key('password-field')),
      matching: find.byType(TextField),
    );
    expect(find.text('Password'), findsOneWidget);
    expect(tester.widget<TextField>(passwordTextField).obscureText, isTrue);
  });

  testWidgets('password visibility toggle reveals and hides the password',
      (tester) async {
    await pumpLoginApp(tester);
    final passwordTextField = find.descendant(
      of: find.byKey(const Key('password-field')),
      matching: find.byType(TextField),
    );

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester.widget<TextField>(passwordTextField).obscureText,
      isFalse,
    );

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(
      tester.widget<TextField>(passwordTextField).obscureText,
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

  testWidgets('submission shows a connection error without claiming success',
      (tester) async {
    final request = Completer<LoginResponse>();
    final repository = _PendingAuthRepository(request);
    await pumpLoginApp(tester, repository: repository);
    await enterValidForm(tester);

    await tapLogin(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Signed in successfully.'), findsNothing);

    request.completeError(
      const ApiException(
        kind: ApiFailureKind.connection,
        message: 'Cannot reach the server.',
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Cannot reach the server.'), findsOneWidget);
    expect(find.text('Signed in successfully.'), findsNothing);
    expect(find.byKey(const Key('login-button')), findsOneWidget);
  });

  testWidgets('login button is disabled while submission is loading',
      (tester) async {
    final request = Completer<LoginResponse>();
    final repository = _PendingAuthRepository(request);
    await pumpLoginApp(tester, repository: repository);
    await enterValidForm(tester);

    await tapLogin(tester);

    final button = tester.widget<FilledButton>(
      find.byKey(const Key('login-button')),
    );
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}

class _PendingAuthRepository extends AuthRepository {
  _PendingAuthRepository(this._response) : super(Dio());

  final Completer<LoginResponse> _response;

  @override
  Future<LoginResponse> login({
    required String email,
    required String password,
  }) {
    return _response.future;
  }
}
