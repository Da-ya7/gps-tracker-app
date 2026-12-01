import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';
import '../app_typography.dart';
import 'pulse_dot.dart';

enum StatusBadgeTone { live, active, warning, error, neutral }

/// Pill badge communicating live telemetry or operational state.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusBadgeTone.live,
    this.showDot = true,
    this.animateDot = true,
    this.uppercase = true,
    this.trailingIcon,
    this.semanticsLabel,
  });

  final String label;
  final StatusBadgeTone tone;
  final bool showDot;
  final bool animateDot;
  final bool uppercase;
  final IconData? trailingIcon;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (bg, fg, dot) = switch (tone) {
      StatusBadgeTone.live => (
          colors.liveTint,
          colors.onPrimaryFixedVariant,
          colors.primaryContainer,
        ),
      StatusBadgeTone.active => (
          colors.secondaryFixed,
          colors.onSecondaryFixed,
          colors.secondary,
        ),
      StatusBadgeTone.warning => (
          colors.warningBg,
          colors.tertiary,
          colors.tertiary,
        ),
      StatusBadgeTone.error => (
          colors.errorTint,
          colors.error,
          colors.error,
        ),
      StatusBadgeTone.neutral => (
          colors.surfaceContainer,
          colors.onSurfaceVariant,
          colors.outline,
        ),
    };

    return Semantics(
      label: semanticsLabel ?? label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showDot) ...[
              PulseDot(
                color: dot,
                size: 7,
                animate: animateDot &&
                    (tone == StatusBadgeTone.live ||
                        tone == StatusBadgeTone.active),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
            ],
            Flexible(
              child: Text(
                uppercase ? label.toUpperCase() : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.telemetry(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  height: 1.1,
                  letterSpacing: uppercase ? 0.6 : 0.1,
                ),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(trailingIcon, size: 13, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}
