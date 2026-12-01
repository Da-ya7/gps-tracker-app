import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets/trackline_components.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: const TrackLineAppBar(
        title: 'GPS Vehicle Tracker',
        showBrandMark: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TrackLineBrandMark(size: 64),
                  const SizedBox(height: 24),
                  Text(
                    'Welcome to your\nvehicle tracker',
                    style: textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'A simple place to get started. Your vehicle information '
                    'and tracking tools will be available here.',
                    style: textTheme.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TrackLineCard(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colors.liveTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.location_searching_rounded,
                            color: colors.primary,
                            semanticLabel: 'Vehicle tracking status',
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tracking is coming soon',
                                style: textTheme.titleLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Vehicle tracking features will be available '
                                'in an upcoming phase.',
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
