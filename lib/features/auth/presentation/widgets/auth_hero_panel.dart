import 'package:material_ui/material_ui.dart';

import '../../../../app/design/design.dart';
import '../../../../app/widgets/trackline_components.dart';

/// Shared desktop hero panel used by authentication screens (Login & Sign up).
class AuthHeroPanel extends StatelessWidget {
  const AuthHeroPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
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
              const AuthComplianceMetricsRow(),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthComplianceMetricsRow extends StatelessWidget {
  const AuthComplianceMetricsRow({super.key});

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
