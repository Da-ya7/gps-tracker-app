import 'package:material_ui/material_ui.dart';

import '../design/design.dart';

/// Shared TrackLine UI primitives backed by the theme-aware design tokens.
class TrackLineCard extends StatelessWidget {
  const TrackLineCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius = AppRadius.lg,
    this.backgroundColor,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: padding,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      elevated: elevated,
      child: child,
    );
  }
}

class TrackLineInsetPanel extends StatelessWidget {
  const TrackLineInsetPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.borderRadius = AppRadius.md,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      padding: padding,
      child: child,
    );
  }
}

enum TrackLineTone { live, active, warning, error, neutral }

class TrackLineStatusPill extends StatelessWidget {
  const TrackLineStatusPill({
    super.key,
    required this.label,
    this.tone = TrackLineTone.live,
    this.showDot = true,
    this.uppercase = true,
  });

  final String label;
  final TrackLineTone tone;
  final bool showDot;
  final bool uppercase;

  @override
  Widget build(BuildContext context) {
    return StatusBadge(
      label: label,
      tone: switch (tone) {
        TrackLineTone.live => StatusBadgeTone.live,
        TrackLineTone.active => StatusBadgeTone.active,
        TrackLineTone.warning => StatusBadgeTone.warning,
        TrackLineTone.error => StatusBadgeTone.error,
        TrackLineTone.neutral => StatusBadgeTone.neutral,
      },
      showDot: showDot,
      uppercase: uppercase,
    );
  }
}

class TrackLineBeaconDot extends StatelessWidget {
  const TrackLineBeaconDot({
    super.key,
    this.color,
    this.size = 8,
  });

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return PulseDot(color: color, size: size);
  }
}

/// Vector brand mark matching the TrackLine Telematics aesthetic.
class TrackLineBrandMark extends StatelessWidget {
  const TrackLineBrandMark({
    super.key,
    this.size = 64,
    this.showVerifiedBadge = false,
  });

  final double size;
  final bool showVerifiedBadge;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final badgeSize = size * 0.28;
    return SizedBox(
      width: size + (showVerifiedBadge ? badgeSize * 0.25 : 0),
      height: size + (showVerifiedBadge ? badgeSize * 0.25 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(size * 0.24),
              border: Border.all(color: colors.border),
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: EdgeInsets.all(size * 0.18),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors.primaryContainer,
                    colors.primary,
                  ],
                ),
                borderRadius: BorderRadius.circular(size * 0.16),
              ),
              child: Icon(
                Icons.navigation_rounded,
                color: colors.onPrimary,
                size: size * 0.36,
                semanticLabel: 'TrackLine GPS logo',
              ),
            ),
          ),
          if (showVerifiedBadge)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.surfaceContainerLowest,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.check,
                  color: colors.onPrimary,
                  size: badgeSize * 0.56,
                  semanticLabel: 'Verified session',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TrackLineAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TrackLineAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.showBrandMark = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool showBrandMark;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withValues(alpha: 0.94),
        border: Border(
          bottom: BorderSide(color: colors.divider, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadowColor,
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpacing.sm),
                ] else if (showBrandMark) ...[
                  const SizedBox(width: 4),
                  const TrackLineBrandMark(size: 36),
                  const SizedBox(width: AppSpacing.md - 2),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelCaps(context),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TrackLineBackButton extends StatelessWidget {
  const TrackLineBackButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerLow,
        foregroundColor: colors.onSurface,
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
      ),
      icon: Icon(
        Icons.arrow_back_rounded,
        size: 20,
        semanticLabel: tooltip,
      ),
    );
  }
}

class TrackLineErrorBanner extends StatelessWidget {
  const TrackLineErrorBanner({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ErrorState(
      message: message,
      onRetry: onRetry,
    );
  }
}
