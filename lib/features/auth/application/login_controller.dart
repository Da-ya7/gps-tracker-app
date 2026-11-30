import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import 'auth_providers.dart';
import 'auth_state.dart';

final loginControllerProvider =
    NotifierProvider<LoginController, LoginState>(LoginController.new);

class LoginState {
  const LoginState({
    this.isPasswordVisible = false,
    this.isLoading = false,
    this.message,
    this.isSuccess = false,
  });

  final bool isPasswordVisible;
  final bool isLoading;
  final String? message;
  final bool isSuccess;

  LoginState copyWith({
    bool? isPasswordVisible,
    bool? isLoading,
    String? message,
    bool? isSuccess,
    bool clearMessage = false,
  }) {
    return LoginState(
      isPasswordVisible: isPasswordVisible ?? this.isPasswordVisible,
      isLoading: isLoading ?? this.isLoading,
      message: clearMessage ? null : message ?? this.message,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

class LoginController extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  void togglePasswordVisibility() {
    state = state.copyWith(isPasswordVisible: !state.isPasswordVisible);
  }

  Future<void> submit({
    required String email,
    required String password,
  }) async {
    if (state.isLoading) return;

    state = state.copyWith(
      isLoading: true,
      isSuccess: false,
      clearMessage: true,
    );

    try {
      final response = await ref.read(authRepositoryProvider).login(
            email: email.trim(),
            password: password,
          );
      ref
          .read(authStateProvider.notifier)
          .setAuthenticated(response.accessToken);
      state = state.copyWith(
        isLoading: false,
        isSuccess: true,
        message: 'Signed in successfully.',
      );
    } on ApiException catch (exception) {
      state = state.copyWith(
        isLoading: false,
        isSuccess: false,
        message: exception.message,
      );
    }
  }
}
