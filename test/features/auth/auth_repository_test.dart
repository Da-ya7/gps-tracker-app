import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_tracker_app/core/errors/api_exception.dart';
import 'package:gps_tracker_app/features/auth/data/auth_repository.dart';
import 'package:gps_tracker_app/features/auth/data/login_response.dart';

void main() {
  test('sends email and password to the backend login endpoint', () async {
    late RequestOptions request;
    final dio = _createDio((options) {
      request = options;
      return _jsonResponse({
        'access_token': 'header.payload.signature',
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
        'access_token': 'header.payload.signature',
        'token_type': 'bearer',
      }),
    );
    addTearDown(() => dio.close(force: true));

    final result = await AuthRepository(dio).login(
      email: 'driver@example.com',
      password: 'sample-password',
    );

    expect(result.accessToken, 'header.payload.signature');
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
        'access_token': 'header.payload.signature',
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
}

Dio _createDio(_ResponseHandler handler) {
  return Dio(BaseOptions(baseUrl: 'http://unit.test'))
    ..httpClientAdapter = _MockHttpClientAdapter(handler);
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

class _MockHttpClientAdapter implements HttpClientAdapter {
  _MockHttpClientAdapter(this._handler);

  final _ResponseHandler _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}
