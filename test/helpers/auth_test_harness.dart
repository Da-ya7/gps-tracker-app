import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gps_tracker_app/core/network/api_client.dart';
import 'package:gps_tracker_app/core/storage/token_storage.dart';
import 'package:gps_tracker_app/features/auth/application/auth_controller.dart';

import 'mock_http_client_adapter.dart';

class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage({this.token});

  String? token;
  bool failRead = false;
  bool failWrite = false;
  bool failDelete = false;
  int readCount = 0;
  int writeCount = 0;
  int deleteCount = 0;

  @override
  Future<String?> readToken() async {
    readCount++;
    if (failRead) throw const TokenStorageException();
    return token;
  }

  @override
  Future<void> writeToken(String value) async {
    writeCount++;
    if (failWrite) throw const TokenStorageException();
    token = value;
  }

  @override
  Future<void> deleteToken() async {
    deleteCount++;
    if (failDelete) throw const TokenStorageException();
    token = null;
  }
}

class AuthTestHarness {
  AuthTestHarness._({
    required this.container,
    required this.apiClient,
    required this.storage,
  });

  final ProviderContainer container;
  final ApiClient apiClient;
  final MemoryTokenStorage storage;

  factory AuthTestHarness({
    required MockResponseHandler responseHandler,
    MemoryTokenStorage? storage,
  }) {
    final tokenStorage = storage ?? MemoryTokenStorage();
    late ProviderContainer container;
    final apiClient = ApiClient(
      baseUrl: 'http://unit.test',
      tokenStorage: tokenStorage,
      onUnauthorized: () =>
          container.read(authControllerProvider.notifier).handleUnauthorized(),
    );
    apiClient.dio.httpClientAdapter =
        MockHttpClientAdapter(responseHandler);
    container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(tokenStorage),
        apiClientProvider.overrideWithValue(apiClient),
      ],
    );
    return AuthTestHarness._(
      container: container,
      apiClient: apiClient,
      storage: tokenStorage,
    );
  }

  void dispose() {
    apiClient.dio.close(force: true);
    container.dispose();
  }
}
