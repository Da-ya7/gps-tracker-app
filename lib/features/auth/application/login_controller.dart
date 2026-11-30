import 'package:flutter_riverpod/flutter_riverpod.dart';

final loginControllerProvider =
    NotifierProvider<LoginController, LoginState>(LoginController.new);

class LoginState {
  const LoginState({
    this.isPasswordVisible = false,
    this.isLoading = false,
    this.message,
  });

  final bool isPasswordVisible;
  final bool isLoading;
  final String? message;

  LoginState copyWith({
    bool? isPasswordVisible,
    bool? isLoading,
    String? message,
    bool clearMessage = false,
  }) {
    return LoginState(
      isPasswordVisible: isPasswordVisible ?? this.isPasswordVisible,
      isLoading: isLoading ?? this.isLoading,
      message: clearMessage ? null : message ?? this.message,
    );
  }
}

class LoginController extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  void togglePasswordVisibility() {
    state = state.copyWith(isPasswordVisible: !state.isPasswordVisible);
  }

  Future<void> submit() async {
    if (state.isLoading) return;

    state = state.copyWith(isLoading: true, clearMessage: true);

    // Keep a brief loading state for the UI; no network request is made here.
    await Future<void>.delayed(const Duration(milliseconds: 600));

    state = state.copyWith(
      isLoading: false,
      message: 'Backend authentication will be connected in Phase 3.',
    );
  }
}
