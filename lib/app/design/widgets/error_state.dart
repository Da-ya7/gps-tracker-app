import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_radius.dart';
import '../app_spacing.dart';

/// Standardized inline error & offline banner with accessible retry action.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Retry',
    this.isOffline = false,
    this.title,
  });

  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool isOffline;
  final String? title;

  bool get _looksOffline {
    if (isOffline) return true;
    final lower = message.toLowerCase();
    return lower.contains('reach the server') ||
        lower.contains('connection') ||
        lower.contains('offline') ||
        lower.contains('timed out') ||
        lower.contains('network');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final offline = _looksOffline;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: colors.errorTint,
        borderRadius: BorderRadius.circular(AppRadius.md + 2),
        border: Border.all(color: colors.errorContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                offline ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
                size: 20,
                color: colors.error,
                semanticLabel: offline ? 'Connection offline' : 'Error',
              ),
              const SizedBox(width: AppSpacing.md - 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) ...[
                      Text(
                        title!,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: colors.onErrorContainer,
                            ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      message,
                      style: TextStyle(
                        color: colors.onErrorContainer,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.sm + 2),
            Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: TextButton.icon(
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.error,
                    backgroundColor: colors.surfaceContainerLowest,
                    minimumSize: const Size(88, AppSpacing.minTouchTarget),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(retryLabel),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
