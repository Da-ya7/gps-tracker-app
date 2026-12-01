import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../application/auth_controller.dart';
import '../application/auth_state.dart';

class SessionErrorScreen extends ConsumerWidget {
  const SessionErrorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final authState = ref.watch(authControllerProvider);
    final isRetrying = authState.status == AuthStatus.initializing;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SectionCard(
                borderRadius: AppRadius.xl,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: colors.errorTint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.cloud_off_rounded,
                          size: 28,
                          color: colors.error,
                          semanticLabel: 'Session verification offline',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Could not verify your session',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      authState.message ??
                          'Check your connection and try again.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      height: AppSpacing.minTouchTarget,
                      child: FilledButton(
                        onPressed: isRetrying
                            ? null
                            : () => unawaited(
                                  ref
                                      .read(authControllerProvider.notifier)
                                      .restoreSession(),
                                ),
                        child: isRetrying
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: colors.onPrimaryContainer,
                                  semanticsLabel: 'Retrying session',
                                ),
                              )
                            : const Text('Retry'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    SizedBox(
                      height: AppSpacing.minTouchTarget,
                      child: OutlinedButton(
                        onPressed: () => context.go('/login'),
                        child: const Text('Go to login'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
