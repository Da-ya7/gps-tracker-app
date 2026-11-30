import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import '../application/auth_state.dart';

class AuthenticatedSessionScreen extends ConsumerWidget {
  const AuthenticatedSessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final currentUser = authState.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('GPS Vehicle Tracker')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 18),
                Text(
                  currentUser == null
                      ? 'You are signed in.'
                      : 'Welcome, ${currentUser.name}.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (currentUser != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    currentUser.email,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 28),
                FilledButton.tonal(
                  onPressed: authState.status == AuthStatus.loggingOut
                      ? null
                      : () => unawaited(
                            ref.read(authControllerProvider.notifier).logout(),
                          ),
                  child: authState.status == AuthStatus.loggingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Log out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
