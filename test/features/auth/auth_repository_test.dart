import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';
import 'package:gps_tracker_app/features/auth/application/auth_state.dart';
import 'package:gps_tracker_app/features/auth/data/auth_repository.dart';
import 'package:gps_tracker_app/features/auth/data/login_response.dart';

import '../../helpers/auth_test_harness.dart';
import '../../helpers/mock_http_client_adapter.dart';

void main() {
  test('sends email and password to the backend login endpoint', () async {
    late RequestOptions request;
    final dio = _createDio((options) {
      request = options;
      return _jsonResponse({
        'access_token': 'mock-access-token',
        'token_type': 'bearer',
      });
    });
    addTearDown(() => dio.close(force: true));

    await AuthRepository(dio).login(
      email: 'driver@example.com',
      password: 'sample-password',
    );

    expect(request.method, 'POST');
    expect(request.path, '/api/v1/auth/login');
    final requestBody = request.data is String
        ? jsonDecode(request.data as String)
        : request.data;
    expect(
      requestBody,
      {'email': 'driver@example.com', 'password': 'sample-password'},
    );
  });

  test('parses the backend bearer response and extracts access_token',
      () async {
    final dio = _createDio(
      (_) => _jsonResponse({
        'access_token': 'mock-access-token',
        'token_type': 'bearer',
      }),
    );
    addTearDown(() => dio.close(force: true));

    final result = await AuthRepository(dio).login(
      email: 'driver@example.com',
      password: 'sample-password',
    );

    expect(result.accessToken, 'mock-access-token');
    expect(result.tokenType, 'bearer');
  });

  test('maps invalid credentials to a user-safe error', () async {
    await _expectHttpFailure(
      statusCode: 401,
      expectedKind: ApiFailureKind.invalidCredentials,
    );
  });

  test('maps an inactive account to a user-safe error', () async {
    await _expectHttpFailure(
      statusCode: 403,
      expectedKind: ApiFailureKind.inactiveAccount,
    );
  });

  test('maps backend validation errors', () async {
    await _expectHttpFailure(
      statusCode: 422,
      expectedKind: ApiFailureKind.validation,
    );
  });

  test('maps server failures without exposing the response body', () async {
    final error = await _captureHttpFailure(
      statusCode: 500,
      body: {'detail': 'database password or traceback'},
    );

    expect(error.kind, ApiFailureKind.server);
    expect(error.message, isNot(contains('database password')));
    expect(error.message, isNot(contains('traceback')));
  });

  test('maps connection failures separately from credential failures',
      () async {
    final dio = _createDio((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    });
    addTearDown(() => dio.close(force: true));

    await expectLater(
      AuthRepository(dio).login(
        email: 'driver@example.com',
        password: 'sample-password',
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.connection,
        ),
      ),
    );
  });

  test('maps timeouts to a retry message', () async {
    final dio = _createDio((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
      );
    });
    addTearDown(() => dio.close(force: true));

    await expectLater(
      AuthRepository(dio).login(
        email: 'driver@example.com',
        password: 'sample-password',
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.timeout,
        ),
      ),
    );
  });

  test('rejects a malformed login response', () async {
    final dio = _createDio(
      (_) => _jsonResponse({'token': 'not-the-backend-field'}),
    );
    addTearDown(() => dio.close(force: true));

    await expectLater(
      AuthRepository(dio).login(
        email: 'driver@example.com',
        password: 'sample-password',
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.unexpectedResponse,
        ),
      ),
    );
  });

  test('rejects an empty access token', () {
    expect(
      () => LoginResponse.fromJson({
        'access_token': '   ',
        'token_type': 'bearer',
      }),
      throwsA(isA<ApiException>()),
    );
  });

  test('rejects a non-bearer token type', () {
    expect(
      () => LoginResponse.fromJson({
        'access_token': 'mock-access-token',
        'token_type': 'basic',
      }),
      throwsA(isA<ApiException>()),
    );
  });

  test('maps malformed JSON to an unexpected-response error', () async {
    final dio = _createDio(
      (_) => ResponseBody.fromString(
        '{not-json',
        200,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      ),
    );
    addTearDown(() => dio.close(force: true));

    await expectLater(
      AuthRepository(dio).login(
        email: 'driver@example.com',
        password: 'sample-password',
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiFailureKind.unexpectedResponse,
        ),
      ),
    );
  });

  group('register', () {
    test('sends name, email, password to register endpoint and saves token via controller',
        () async {
      late RequestOptions registerRequest;
      final storage = MemoryTokenStorage();
      final harness = AuthTestHarness(
        storage: storage,
        responseHandler: (options) {
          if (options.path == '/api/v1/auth/register') {
            registerRequest = options;
            return _jsonResponse(
              {
                'access_token': 'registered-jwt-token',
                'token_type': 'bearer',
              },
              statusCode: 201,
            );
          }
          return _jsonResponse({
            'id': 99,
            'email': 'newrider@example.com',
            'name': 'New Rider',
            'is_active': true,
            'created_at': '2026-12-02T06:00:00Z',
          });
        },
      );
      addTearDown(harness.dispose);

      await harness.container.read(authControllerProvider.notifier).register(
            name: ' New Rider ',
            email: ' newrider@example.com ',
            password: 'StrongPassword123!',
          );

      expect(registerRequest.method, 'POST');
      expect(registerRequest.path, '/api/v1/auth/register');
      final body = registerRequest.data is String
          ? jsonDecode(registerRequest.data as String)
          : registerRequest.data;
      expect(body, {
        'name': 'New Rider',
        'email': 'newrider@example.com',
        'password': 'StrongPassword123!',
      });
      expect(storage.token, 'registered-jwt-token');
      expect(
        harness.container.read(authControllerProvider).status,
        AuthStatus.authenticated,
      );
    });

    test('maps 409, 422, and 429 register errors cleanly', () async {
      for (final entry in [
        (
          code: 409,
          kind: ApiFailureKind.conflict,
          message: 'This email is already registered',
        ),
        (
          code: 422,
          kind: ApiFailureKind.validation,
          message:
              'Please check your name, email, and password and try again.',
        ),
        (
          code: 429,
          kind: ApiFailureKind.rateLimited,
          message: 'Too many attempts, try again in a minute',
        ),
      ]) {
        final dio = _createDio(
          (_) => _jsonResponse(
            {'detail': 'error detail'},
            statusCode: entry.code,
          ),
        );
        await expectLater(
          AuthRepository(dio).register(
            name: 'Rider',
            email: 'rider@example.com',
            password: 'StrongPassword123!',
          ),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kind, 'kind', entry.kind)
                .having((e) => e.message, 'message', entry.message)
                .having((e) => e.statusCode, 'statusCode', entry.code),
          ),
        );
        dio.close(force: true);
      }
    });
  });
}

Dio _createDio(_ResponseHandler handler) {
  return Dio(BaseOptions(baseUrl: 'http://unit.test'))
    ..httpClientAdapter = MockHttpClientAdapter(handler);
}

Future<void> _expectHttpFailure({
  required int statusCode,
  required ApiFailureKind expectedKind,
}) async {
  final error = await _captureHttpFailure(statusCode: statusCode);
  expect(error.kind, expectedKind);
}

Future<ApiException> _captureHttpFailure({
  required int statusCode,
  Map<String, Object?> body = const {'detail': 'private backend detail'},
}) async {
  final dio = _createDio((_) => _jsonResponse(body, statusCode: statusCode));
  addTearDown(() => dio.close(force: true));

  try {
    await AuthRepository(dio).login(
      email: 'driver@example.com',
      password: 'sample-password',
    );
  } on ApiException catch (error) {
    return error;
  }
  fail('Expected the login request to fail with HTTP $statusCode.');
}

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

typedef _ResponseHandler = ResponseBody Function(RequestOptions options);
