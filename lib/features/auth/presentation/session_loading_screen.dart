import 'package:material_ui/material_ui.dart';

import '../../../app/design/design.dart';
import '../../../app/widgets/trackline_components.dart';

class SessionLoadingScreen extends StatelessWidget {
  const SessionLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TrackLineBrandMark(size: 80, showVerifiedBadge: true),
                const SizedBox(height: AppSpacing.xl - 4),
                Text(
                  'TrackLine',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'GPS Vehicle Tracker',
                  textAlign: TextAlign.center,
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: colors.primary,
                    semanticsLabel: 'Checking saved session',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
