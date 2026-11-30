import '../data/current_user.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticating,
  authenticated,
  loggingOut,
  error,
}

class AuthState {
  const AuthState({
    this.status = AuthStatus.initializing,
    this.currentUser,
    this.message,
  });

  final AuthStatus status;
  final CurrentUser? currentUser;
  final String? message;

  bool get isAuthenticated => status == AuthStatus.authenticated;
}
