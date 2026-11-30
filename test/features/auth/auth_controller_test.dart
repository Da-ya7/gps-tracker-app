import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_providers.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/auth/application/login_controller.dart';
import 'package:gps_tracker_app/features/auth/data/auth_repository.dart';
import 'package:gps_tracker_app/features/auth/data/login_response.dart';

void main() {
  test('successful login stores the token in in-memory auth state', () async {
    final repository = _FakeAuthRepository(
      (_, __) async => const LoginResponse(
        accessToken: 'header.payload.signature',
        tokenType: 'bearer',
      ),
    );
    final container = _createContainer(repository);
    addTearDown(container.dispose);

    await container.read(loginControllerProvider.notifier).submit(
          email: 'driver@example.com',
          password: 'sample-password',
        );

    expect(container.read(authStateProvider).isAuthenticated, isTrue);
    expect(
      container.read(authStateProvider).accessToken,
      'header.payload.signature',
    );
    expect(container.read(loginControllerProvider).isSuccess, isTrue);
    expect(
      container.read(loginControllerProvider).message,
      'Signed in successfully.',
    );
  });

  test('failed login does not authenticate the user', () async {
    final repository = _FakeAuthRepository(
      (_, __) async => throw const ApiException(
        kind: ApiFailureKind.invalidCredentials,
        message: 'The email or password is incorrect.',
        statusCode: 401,
      ),
    );
    final container = _createContainer(repository);
    addTearDown(container.dispose);

    await container.read(loginControllerProvider.notifier).submit(
          email: 'driver@example.com',
          password: 'sample-password',
        );

    expect(container.read(authStateProvider).isAuthenticated, isFalse);
    expect(container.read(loginControllerProvider).isSuccess, isFalse);
    expect(
      container.read(loginControllerProvider).message,
      'The email or password is incorrect.',
    );
  });

  test('ignores repeated submit while a login request is pending', () async {
    final response = Completer<LoginResponse>();
    final repository = _FakeAuthRepository((_, __) => response.future);
    final container = _createContainer(repository);
    addTearDown(container.dispose);
    final controller = container.read(loginControllerProvider.notifier);

    final firstRequest = controller.submit(
      email: 'driver@example.com',
      password: 'sample-password',
    );
    final secondRequest = controller.submit(
      email: 'driver@example.com',
      password: 'sample-password',
    );

    expect(repository.calls, 1);
    expect(container.read(loginControllerProvider).isLoading, isTrue);

    response.complete(
      const LoginResponse(
        accessToken: 'header.payload.signature',
        tokenType: 'bearer',
      ),
    );
    await Future.wait([firstRequest, secondRequest]);

    expect(repository.calls, 1);
    expect(container.read(authStateProvider).isAuthenticated, isTrue);
  });
}

ProviderContainer _createContainer(AuthRepository repository) {
  return ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this._handler) : super(Dio());

  final Future<LoginResponse> Function(String email, String password) _handler;
  int calls = 0;

  @override
  Future<LoginResponse> login({
    required String email,
    required String password,
  }) {
    calls++;
    return _handler(email, password);
  }
}
