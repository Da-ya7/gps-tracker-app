import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';

import '../../helpers/auth_test_harness.dart';

void main() {
  test('no saved token starts as unauthenticated without an API call',
      () async {
    var requestCount = 0;
    final harness = AuthTestHarness(
      responseHandler: (_) {
        requestCount++;
        throw StateError('No request is expected without a token.');
      },
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(requestCount, 0);
  });

  test('valid saved token restores the user from the backend profile',
      () async {
    final harness = AuthTestHarness(
      storage: MemoryTokenStorage(token: 'stored-jwt'),
      responseHandler: (_) => _userResponse(),
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    final state = harness.container.read(authControllerProvider);
    expect(state.status, AuthStatus.authenticated);
    expect(state.currentUser?.id, 42);
    expect(state.currentUser?.email, 'driver@example.com');
    expect(state.currentUser?.name, 'Test Driver');
    expect(state.currentUser?.isActive, isTrue);
  });

  test('expired token is deleted when the backend responds 401', () async {
    final storage = MemoryTokenStorage(token: 'expired-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) => _jsonResponse(
        {'detail': 'Could not validate credentials'},
        statusCode: 401,
      ),
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    expect(storage.token, isNull);
    expect(storage.deleteCount, 1);
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
  });

  test('invalid token is deleted when the backend responds 401', () async {
    final storage = MemoryTokenStorage(token: 'invalid-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) => _jsonResponse(
        {'detail': 'Could not validate credentials'},
        statusCode: 401,
      ),
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    expect(storage.token, isNull);
    expect(
      harness.container.read(authControllerProvider).message,
      'Your session expired. Please sign in again.',
    );
  });

  test('backend connection failure preserves a possibly valid token',
      () async {
    final storage = MemoryTokenStorage(token: 'possibly-valid-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (options) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      },
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    expect(storage.token, 'possibly-valid-jwt');
    expect(storage.deleteCount, 0);
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.error,
    );
    expect(
      harness.container.read(authControllerProvider).message,
      contains('Cannot reach the server'),
    );
  });

  test('secure storage read failure shows an error without calling the API',
      () async {
    final storage = MemoryTokenStorage()..failRead = true;
    var requestCount = 0;
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) {
        requestCount++;
        return _userResponse();
      },
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.error,
    );
    expect(
      harness.container.read(authControllerProvider).message,
      contains('Secure storage'),
    );
    expect(requestCount, 0);
  });

  test('successful login saves the backend access token securely',
      () async {
    final storage = MemoryTokenStorage();
    late RequestOptions loginRequest;
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (options) {
        if (options.path == '/api/v1/auth/login') {
          loginRequest = options;
          return _jsonResponse({
            'access_token': 'mock-access-token',
            'token_type': 'bearer',
          });
        }
        return _userResponse();
      },
    );
    addTearDown(harness.dispose);

    await harness.container.read(authControllerProvider.notifier).login(
          email: 'driver@example.com',
          password: 'sample-password',
        );

    expect(storage.token, 'mock-access-token');
    expect(storage.writeCount, 1);
    expect(loginRequest.path, '/api/v1/auth/login');
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.authenticated,
    );
    expect(
      harness.container.read(authControllerProvider).currentUser?.name,
      'Test Driver',
    );
  });

  test('secure storage write failure does not authenticate the user',
      () async {
    final storage = MemoryTokenStorage()..failWrite = true;
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) => _jsonResponse({
        'access_token': 'mock-access-token',
        'token_type': 'bearer',
      }),
    );
    addTearDown(harness.dispose);

    await harness.container.read(authControllerProvider.notifier).login(
          email: 'driver@example.com',
          password: 'sample-password',
        );

    final state = harness.container.read(authControllerProvider);
    expect(storage.token, isNull);
    expect(state.status, AuthStatus.unauthenticated);
    expect(state.message, contains('securely save'));
  });

  test('profile connection failure after login preserves the saved token',
      () async {
    final storage = MemoryTokenStorage();
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (options) {
        if (options.path == '/api/v1/auth/login') {
          return _jsonResponse({
            'access_token': 'mock-access-token',
            'token_type': 'bearer',
          });
        }
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      },
    );
    addTearDown(harness.dispose);

    await harness.container.read(authControllerProvider.notifier).login(
          email: 'driver@example.com',
          password: 'sample-password',
        );

    expect(storage.token, 'mock-access-token');
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.error,
    );
  });

  test('logout deletes the stored token and clears user state', () async {
    final storage = MemoryTokenStorage(token: 'saved-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) => _userResponse(),
    );
    addTearDown(harness.dispose);
    final controller = harness.container.read(authControllerProvider.notifier);

    await controller.restoreSession();
    await controller.logout();

    final state = harness.container.read(authControllerProvider);
    expect(storage.token, isNull);
    expect(storage.deleteCount, 1);
    expect(state.status, AuthStatus.unauthenticated);
    expect(state.currentUser, isNull);
  });

  test('protected profile request attaches the stored Bearer token',
      () async {
    final storage = MemoryTokenStorage(token: 'stored-jwt');
    late RequestOptions request;
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (options) {
        request = options;
        return _userResponse();
      },
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authRepositoryProvider)
        .getCurrentUser();

    expect(request.headers['Authorization'], 'Bearer stored-jwt');
  });

  test('public login request does not receive a previously stored token',
      () async {
    final storage = MemoryTokenStorage(token: 'old-jwt');
    late RequestOptions request;
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (options) {
        request = options;
        return _jsonResponse({
          'access_token': 'new-jwt',
          'token_type': 'bearer',
        });
      },
    );
    addTearDown(harness.dispose);

    await harness.container.read(authRepositoryProvider).login(
          email: 'driver@example.com',
          password: 'sample-password',
        );

    expect(
      request.headers.keys.any(
        (key) => key.toLowerCase() == 'authorization',
      ),
      isFalse,
    );
    expect(storage.readCount, 0);
  });

  test('simultaneous protected 401 responses invalidate once', () async {
    var requestCount = 0;
    final storage = MemoryTokenStorage(token: 'stored-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) {
        requestCount++;
        if (requestCount == 1) return _userResponse();
        return _jsonResponse(
          {'detail': 'Could not validate credentials'},
          statusCode: 401,
        );
      },
    );
    addTearDown(harness.dispose);
    final controller = harness.container.read(authControllerProvider.notifier);
    final repository = harness.container.read(authRepositoryProvider);
    await controller.restoreSession();
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.authenticated,
    );

    await Future.wait<void>([
      expectLater(
        repository.getCurrentUser(),
        throwsA(isA<ApiException>()),
      ),
      expectLater(
        repository.getCurrentUser(),
        throwsA(isA<ApiException>()),
      ),
    ]);

    expect(storage.deleteCount, 1);
    expect(storage.token, isNull);
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.unauthenticated,
    );
  });

  test('malformed current-user response does not restore a session',
      () async {
    final storage = MemoryTokenStorage(token: 'saved-jwt');
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) => _jsonResponse({'email': 'driver@example.com'}),
    );
    addTearDown(harness.dispose);

    await harness.container
        .read(authControllerProvider.notifier)
        .restoreSession();

    expect(storage.token, 'saved-jwt');
    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.error,
    );
  });

  test('secure storage failure during logout blocks authenticated state',
      () async {
    final storage = MemoryTokenStorage(token: 'saved-jwt')..failDelete = true;
    final harness = AuthTestHarness(
      storage: storage,
      responseHandler: (_) => _userResponse(),
    );
    addTearDown(harness.dispose);
    final controller = harness.container.read(authControllerProvider.notifier);
    await controller.restoreSession();

    await controller.logout();

    expect(
      harness.container.read(authControllerProvider).status,
      AuthStatus.error,
    );
    expect(
      harness.container.read(authControllerProvider).isAuthenticated,
      isFalse,
    );
  });
}

ResponseBody _userResponse() => _jsonResponse({
      'id': 42,
      'email': 'driver@example.com',
      'name': 'Test Driver',
      'is_active': true,
      'created_at': '2026-01-02T03:04:05Z',
    });

ResponseBody _jsonResponse(
  Map<String, Object?> body, {
  int statusCode = 200,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
  );
}
