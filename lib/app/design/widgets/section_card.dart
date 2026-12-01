import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';

/// Hairline-bordered surface container following TrackLine elevation rules.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius = AppRadius.lg,
    this.backgroundColor,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final resolvedBg = backgroundColor ?? colors.surfaceContainerLowest;
    final resolvedBorder = borderColor ?? colors.border;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: colors.shadowColor,
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: resolvedBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          side: BorderSide(color: resolvedBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: title == null && trailing == null
              ? child
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (title != null)
                          Expanded(
                            child: Text(
                              title!,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        if (trailing != null) trailing!,
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    child,
                  ],
                ),
        ),
      ),
    );
  }
}
