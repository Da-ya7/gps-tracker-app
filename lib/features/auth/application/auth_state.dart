import 'package:flutter_riverpod/flutter_riverpod.dart';

final authStateProvider =
    NotifierProvider<AuthStateController, AuthState>(AuthStateController.new);

class AuthState {
  const AuthState({this.accessToken});

  final String? accessToken;

  bool get isAuthenticated => accessToken != null;
}

class AuthStateController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  void setAuthenticated(String accessToken) {
    state = AuthState(accessToken: accessToken);
  }
}
