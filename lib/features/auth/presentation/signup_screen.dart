import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../../../app/widgets/trackline_components.dart';
import '../application/auth_controller.dart';
import '../application/auth_state.dart';
import 'widgets/auth_hero_panel.dart';

enum _PasswordStrength { empty, weak, fair, strong }

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _hasUppercase = RegExp(r'[A-Z]');
  static final _hasLowercase = RegExp(r'[a-z]');
  static final _hasDigit = RegExp(r'\d');
  static final _hasSymbol = RegExp(r'[^A-Za-z0-9]');

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isConfirmVisible = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  _PasswordStrength _evaluateStrength(String password) {
    if (password.isEmpty) return _PasswordStrength.empty;
    final bytes = utf8.encode(password).length;
    if (password.length < 8 || bytes > 72) {
      return _PasswordStrength.weak;
    }
    var categories = 0;
    if (_hasUppercase.hasMatch(password)) categories++;
    if (_hasLowercase.hasMatch(password)) categories++;
    if (_hasDigit.hasMatch(password)) categories++;
    if (_hasSymbol.hasMatch(password)) categories++;
    if (password.length >= 12 && categories >= 3) {
      return _PasswordStrength.strong;
    }
    if (categories >= 2) {
      return _PasswordStrength.fair;
    }
    return _PasswordStrength.weak;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).register(
          name: _nameController.text,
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
            final isDesktop =
                constraints.maxWidth >= AppSpacing.desktopBreakpoint;
            if (isDesktop) {
              return Row(
                children: [
                  const Expanded(
                    flex: 5,
                    child: AuthHeroPanel(),
                  ),
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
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
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: StatusBadge(
                          label: 'Fleet Onboarding',
                          tone: StatusBadgeTone.neutral,
                          semanticsLabel: 'Fleet Onboarding',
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
                      const AuthComplianceMetricsRow(),
                    ],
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
    final strength = _evaluateStrength(_passwordController.text);

    return SectionCard(
      borderRadius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.xl - 2),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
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
            Text(
              'Create account',
              style: compactHeader
                  ? textTheme.headlineMedium
                  : textTheme.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Register to pick your assigned bus corridor and follow live tracking.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Full name',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const Key('signup-name-field'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                hintText: 'R. Krishnan',
                prefixIcon: Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  semanticLabel: 'Full name',
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your name.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Email',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const Key('signup-email-field'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              decoration: const InputDecoration(
                hintText: 'rider@trackline.internal',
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
            const SizedBox(height: AppSpacing.md),
            Text(
              'Password',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const Key('signup-password-field'),
              controller: _passwordController,
              obscureText: !_isPasswordVisible,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Minimum 8 characters',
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
                final password = value ?? '';
                if (password.isEmpty) {
                  return 'Please enter a password.';
                }
                if (password.length < 8) {
                  return 'Password must be at least 8 characters.';
                }
                if (utf8.encode(password).length > 72) {
                  return 'Password must be at most 72 bytes.';
                }
                return null;
              },
            ),
            if (strength != _PasswordStrength.empty) ...[
              const SizedBox(height: AppSpacing.sm),
              _PasswordStrengthHint(strength: strength),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Confirm password',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: const Key('signup-confirm-field'),
              controller: _confirmController,
              obscureText: !_isConfirmVisible,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Re-enter your password',
                prefixIcon: const Icon(
                  Icons.verified_user_outlined,
                  size: 20,
                  semanticLabel: 'Confirm password',
                ),
                suffixIcon: IconButton(
                  tooltip: _isConfirmVisible
                      ? 'Hide confirm password'
                      : 'Show confirm password',
                  onPressed: () => setState(
                    () => _isConfirmVisible = !_isConfirmVisible,
                  ),
                  icon: Icon(
                    _isConfirmVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    semanticLabel: _isConfirmVisible
                        ? 'Hide confirm password'
                        : 'Show confirm password',
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please confirm your password.';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 52,
              child: FilledButton(
                key: const Key('signup-button'),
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
                              semanticsLabel: 'Creating account',
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          const Text('Creating account...'),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Create account',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: AppSpacing.sm),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            semanticLabel: 'Submit sign up',
                          ),
                        ],
                      ),
              ),
            ),
            if (authState.message != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Container(
                key: const Key('signup-message'),
                child: ErrorState(message: authState.message!),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  'Already have an account?',
                  style: textTheme.bodyMedium,
                ),
                TextButton(
                  key: const Key('login-link'),
                  onPressed: isLoading
                      ? null
                      : () {
                          ref
                              .read(authControllerProvider.notifier)
                              .clearMessage();
                          context.go('/login');
                        },
                  child: const Text('Log in'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordStrengthHint extends StatelessWidget {
  const _PasswordStrengthHint({required this.strength});

  final _PasswordStrength strength;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (label, color, fillFraction, icon) = switch (strength) {
      _PasswordStrength.weak => (
          'Weak · add length or mix letters & numbers',
          colors.error,
          0.34,
          Icons.info_outline_rounded,
        ),
      _PasswordStrength.fair => (
          'Fair · add uppercase, numbers, or symbols',
          colors.tertiary,
          0.67,
          Icons.shield_outlined,
        ),
      _PasswordStrength.strong => (
          'Strong password',
          colors.primary,
          1.0,
          Icons.verified_outlined,
        ),
      _PasswordStrength.empty => (
          '',
          colors.mutedText,
          0.0,
          Icons.info_outline_rounded,
        ),
    };

    return Semantics(
      label: 'Password strength: $label',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: fillFraction,
              minHeight: 4,
              backgroundColor: colors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(icon, size: 14, color: color, semanticLabel: label),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
