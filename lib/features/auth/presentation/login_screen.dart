import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../../../app/widgets/trackline_components.dart';
import '../application/auth_controller.dart';
import '../application/auth_state.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.status == AuthStatus.authenticating;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= AppSpacing.desktopBreakpoint;
            if (isDesktop) {
              return Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: _DesktopHeroPanel(colors: colors),
                  ),
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: _buildFormCard(
                            context,
                            colors: colors,
                            authState: authState,
                            isLoading: isLoading,
                            compactHeader: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth - (AppSpacing.lg * 2),
                  minHeight: constraints.maxHeight > AppSpacing.xxxl
                      ? constraints.maxHeight - AppSpacing.xxxl
                      : 0,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: StatusBadge(
                            label: 'Dispatch Gateway',
                            tone: StatusBadgeTone.neutral,
                            semanticsLabel: 'Dispatch Gateway',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildFormCard(
                          context,
                          colors: colors,
                          authState: authState,
                          isLoading: isLoading,
                          compactHeader: false,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const _ComplianceMetricsRow(),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'TrackLine Fleet Telematics',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFormCard(
    BuildContext context, {
    required AppColors colors,
    required AuthState authState,
    required bool isLoading,
    required bool compactHeader,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return SectionCard(
      borderRadius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.xl - 2),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const TrackLineBrandMark(size: 46),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TrackLine', style: textTheme.headlineSmall),
                      Text(
                        'FLEET TELEMATICS OS',
                        style: AppTypography.labelCaps(
                          context,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (!compactHeader) ...[
              Text.rich(
                TextSpan(
                  style: textTheme.headlineLarge,
                  children: [
                    const TextSpan(text: 'Know where your bus is.\n'),
                    TextSpan(
                      text: 'Right now.',
                      style: TextStyle(color: colors.primaryContainer),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ] else ...[
              Text('Welcome back', style: textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
            ],
            Text(
              'Sign in to access your assigned live route and real-time vehicle telemetry.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xl - 4),
            Row(
              children: [
                Text(
                  'Email',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 14,
                      color: colors.primary,
                      semanticLabel: 'Fleet verified sign-in',
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Fleet ID',
                      style: AppTypography.labelCaps(
                        context,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const Key('email-field'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              decoration: const InputDecoration(
                hintText: 'driver@trackline.internal',
                prefixIcon: Icon(
                  Icons.alternate_email_rounded,
                  size: 20,
                  semanticLabel: 'Email address',
                ),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) {
                  return 'Please enter your email.';
                }
                if (!_emailPattern.hasMatch(email)) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Password',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const Key('password-field'),
              controller: _passwordController,
              obscureText: !_isPasswordVisible,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Enter your password',
                prefixIcon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  semanticLabel: 'Password',
                ),
                suffixIcon: IconButton(
                  tooltip:
                      _isPasswordVisible ? 'Hide password' : 'Show password',
                  onPressed: () => setState(
                    () => _isPasswordVisible = !_isPasswordVisible,
                  ),
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    semanticLabel:
                        _isPasswordVisible ? 'Hide password' : 'Show password',
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your password.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 52,
              child: FilledButton(
                key: const Key('login-button'),
                onPressed: isLoading ? null : _submit,
                child: isLoading
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: colors.onPrimaryContainer,
                              semanticsLabel: 'Signing in',
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          const Text('Authenticating...'),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Log in to TrackLine',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: AppSpacing.sm),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            semanticLabel: 'Submit login',
                          ),
                        ],
                      ),
              ),
            ),
            if (authState.message != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Container(
                key: const Key('login-message'),
                child: ErrorState(message: authState.message!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DesktopHeroPanel extends StatelessWidget {
  const _DesktopHeroPanel({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(right: BorderSide(color: colors.divider)),
      ),
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusBadge(
                label: 'Dispatch Gateway',
                tone: StatusBadgeTone.live,
                semanticsLabel: 'Dispatch Gateway',
              ),
              const SizedBox(height: AppSpacing.xl),
              const TrackLineBrandMark(size: 64, showVerifiedBadge: true),
              const SizedBox(height: AppSpacing.xl),
              Text.rich(
                TextSpan(
                  style: textTheme.displayLarge,
                  children: [
                    const TextSpan(text: 'Know where your bus is.\n'),
                    TextSpan(
                      text: 'Right now.',
                      style: TextStyle(color: colors.primaryContainer),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Real-time GPS tracking, assigned route progress, and historical playback engineered for fleet operations.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const _ComplianceMetricsRow(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComplianceMetricsRow extends StatelessWidget {
  const _ComplianceMetricsRow();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: MetricTile(
            label: 'Fleet Sync',
            value: '5s Live',
            icon: Icons.sensors_rounded,
            iconColor: colors.primary,
            backgroundColor: colors.surfaceContainerLow,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: MetricTile(
            label: 'Session Auth',
            value: 'Bearer TLS',
            icon: Icons.security_rounded,
            iconColor: colors.primary,
            backgroundColor: colors.surfaceContainerLow,
          ),
        ),
      ],
    );
  }
}
