import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Shared TrackLine Light UI primitives used across screens.
class TrackLineCard extends StatelessWidget {
  const TrackLineCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 16,
    this.backgroundColor = AppColors.surfaceContainerLowest,
    this.borderColor = AppColors.border,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      side: BorderSide(color: borderColor),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: elevated
            ? const [
                BoxShadow(
                  color: Color(0x0D101828),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: backgroundColor,
        surfaceTintColor: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class TrackLineInsetPanel extends StatelessWidget {
  const TrackLineInsetPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.borderRadius = 12,
    this.backgroundColor = AppColors.surfaceContainerLow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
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
    final (bg, fg, dot) = switch (tone) {
      TrackLineTone.live => (
          AppColors.liveTint,
          AppColors.onPrimaryFixedVariant,
          AppColors.primary,
        ),
      TrackLineTone.active => (
          AppColors.secondaryFixed,
          AppColors.onSecondaryFixed,
          AppColors.secondary,
        ),
      TrackLineTone.warning => (
          AppColors.warningBg,
          AppColors.tertiary,
          AppColors.tertiary,
        ),
      TrackLineTone.error => (
          AppColors.errorTint,
          AppColors.error,
          AppColors.error,
        ),
      TrackLineTone.neutral => (
          AppColors.surfaceContainer,
          AppColors.onSurfaceVariant,
          AppColors.outline,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            TrackLineBeaconDot(color: dot, size: 7),
            const SizedBox(width: 6),
          ],
          Text(
            uppercase ? label.toUpperCase() : label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: uppercase ? 0.6 : 0.1,
              color: fg,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Static concentric beacon dot that matches Stitch's telemetry dot without
/// infinite animations that would block pumpAndSettle in widget tests.
class TrackLineBeaconDot extends StatelessWidget {
  const TrackLineBeaconDot({
    super.key,
    this.color = AppColors.primary,
    this.size = 8,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.8,
      height: size * 1.8,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 1.8,
            height: size * 1.8,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vector brand mark matching the Stitch TrackLine Light aesthetic.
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
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(size * 0.24),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F00694D),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            padding: EdgeInsets.all(size * 0.2),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryContainer,
                    AppColors.primary,
                  ],
                ),
                borderRadius: BorderRadius.circular(size * 0.16),
              ),
              child: Icon(
                Icons.navigation_rounded,
                color: AppColors.onPrimary,
                size: size * 0.34,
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
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surfaceContainerLowest,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.check,
                  color: AppColors.onPrimary,
                  size: badgeSize * 0.56,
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
    this.leading,
    this.trailing,
    this.showBrandMark = false,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final bool showBrandMark;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(color: AppColors.divider, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 4),
                ] else if (showBrandMark) ...[
                  const SizedBox(width: 4),
                  const TrackLineBrandMark(size: 34),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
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
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceContainerLow,
        foregroundColor: AppColors.onSurface,
        fixedSize: const Size(38, 38),
      ),
      icon: const Icon(Icons.arrow_back_rounded, size: 20),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.errorContainer,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 20,
                color: AppColors.error,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.onErrorContainer,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  backgroundColor: AppColors.surfaceContainerLowest,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
