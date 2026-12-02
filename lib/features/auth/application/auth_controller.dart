import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../data/login_response.dart';
import 'auth_state.dart';

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    tokenStorage: ref.watch(tokenStorageProvider),
    onUnauthorized: () =>
        ref.read(authControllerProvider.notifier).handleUnauthorized(),
  );
  ref.onDispose(() => client.dio.close(force: true));
  return client;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider).dio),
);

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends Notifier<AuthState> {
  Future<void>? _restoreOperation;
  Future<void>? _logoutOperation;
  bool _isHandlingUnauthorized = false;

  @override
  AuthState build() => const AuthState();

  Future<void> restoreSession() async {
    final runningOperation = _restoreOperation;
    if (runningOperation != null) {
      await runningOperation;
      return;
    }
    if (state.status == AuthStatus.authenticated) return;

    final operation = _restoreSession();
    _restoreOperation = operation;
    try {
      await operation;
    } finally {
      _restoreOperation = null;
    }
  }

  Future<void> _restoreSession() async {
    state = const AuthState(status: AuthStatus.initializing);

    try {
      final token = await ref.read(tokenStorageProvider).readToken();
      if (token == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
        return;
      }
      if (token.trim().isEmpty) {
        await _discardInvalidToken();
        return;
      }

      final currentUser =
          await ref.read(authRepositoryProvider).getCurrentUser();
      if (!currentUser.isActive) {
        await _discardInvalidToken();
        return;
      }

      state = AuthState(
        status: AuthStatus.authenticated,
        currentUser: currentUser,
      );
    } on ApiException catch (exception) {
      if (exception.statusCode == 401) {
        await _discardInvalidToken();
      } else {
        state = AuthState(
          status: AuthStatus.error,
          message: exception.message,
        );
      }
    } on TokenStorageException {
      state = const AuthState(
        status: AuthStatus.error,
        message: 'Secure storage is unavailable. Please try again.',
      );
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _authenticateWith(
      () => ref.read(authRepositoryProvider).login(
            email: email.trim(),
            password: password,
          ),
    );
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _authenticateWith(
      () => ref.read(authRepositoryProvider).register(
            name: name.trim(),
            email: email.trim(),
            password: password,
          ),
    );
  }

  void clearMessage() {
    if (state.message == null) return;
    state = AuthState(
      status: state.status,
      currentUser: state.currentUser,
    );
  }

  Future<void> _authenticateWith(
    Future<LoginResponse> Function() authenticate,
  ) async {
    if (state.status == AuthStatus.authenticating) return;

    state = const AuthState(status: AuthStatus.authenticating);
    var tokenSaved = false;
    try {
      final LoginResponse response = await authenticate();
      await ref.read(tokenStorageProvider).writeToken(response.accessToken);
      tokenSaved = true;

      final currentUser =
          await ref.read(authRepositoryProvider).getCurrentUser();
      if (!currentUser.isActive) {
        await _discardInvalidToken();
        return;
      }

      state = AuthState(
        status: AuthStatus.authenticated,
        currentUser: currentUser,
      );
    } on ApiException catch (exception) {
      if (tokenSaved && exception.statusCode == 401) {
        await _discardInvalidToken();
      } else if (tokenSaved) {
        state = AuthState(
          status: AuthStatus.error,
          message: exception.message,
        );
      } else {
        state = AuthState(
          status: AuthStatus.unauthenticated,
          message: exception.message,
        );
      }
    } on TokenStorageException {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        message: 'Could not securely save the session. Please try again.',
      );
    }
  }

  Future<void> logout() async {
    final runningOperation = _logoutOperation;
    if (runningOperation != null) {
      await runningOperation;
      return;
    }

    final operation = _logout();
    _logoutOperation = operation;
    try {
      await operation;
    } finally {
      _logoutOperation = null;
    }
  }

  Future<void> _logout() async {
    state = const AuthState(status: AuthStatus.loggingOut);
    try {
      await ref.read(tokenStorageProvider).deleteToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    } on TokenStorageException {
      state = const AuthState(
        status: AuthStatus.error,
        message: 'Could not securely clear the session. Please retry.',
      );
    }
  }

  Future<void> handleUnauthorized() async {
    if (_isHandlingUnauthorized || !state.isAuthenticated) return;

    _isHandlingUnauthorized = true;
    try {
      await _discardInvalidToken();
    } finally {
      _isHandlingUnauthorized = false;
    }
  }

  Future<void> _discardInvalidToken() async {
    try {
      await ref.read(tokenStorageProvider).deleteToken();
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        message: 'Your session expired. Please sign in again.',
      );
    } on TokenStorageException {
      state = const AuthState(
        status: AuthStatus.error,
        message: 'Could not clear the invalid session from secure storage.',
      );
    }
  }
}
