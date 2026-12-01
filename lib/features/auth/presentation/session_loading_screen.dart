import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/trackline_components.dart';

class SessionLoadingScreen extends StatelessWidget {
  const SessionLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: _RadarGridPainter(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                children: [
                  const TrackLineStatusPill(
                    label: 'Restoring Session',
                    tone: TrackLineTone.neutral,
                  ),
                  const Spacer(),
                  Container(
                    width: 136,
                    height: 136,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryFixed.withValues(alpha: 0.55),
                          blurRadius: 48,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: TrackLineBrandMark(size: 92),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'GPS Vehicle Tracker',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 18,
                        height: 1,
                        color: AppColors.outlineVariant,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'FLEET TELEMATICS',
                        style: textTheme.labelMedium?.copyWith(
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 18,
                        height: 1,
                        color: AppColors.outlineVariant,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Semantics(
                    label: 'Checking saved session',
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.10),
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(11),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.6,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: 180,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: const LinearProgressIndicator(
                              minHeight: 5,
                              backgroundColor: AppColors.surfaceContainerHighest,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Verifying saved session...',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RadarGridPainter extends CustomPainter {
  const _RadarGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.46);
    final ringPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final axisPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    for (final radius in [72.0, 126.0, 184.0]) {
      canvas.drawCircle(center, radius, ringPaint);
    }

    canvas.drawLine(
      Offset(center.dx, center.dy - 210),
      Offset(center.dx, center.dy + 210),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center.dx - 210, center.dy),
      Offset(center.dx + 210, center.dy),
      axisPaint,
    );

    final nodeA = Offset(
      center.dx + 126 * math.cos(-0.65),
      center.dy + 126 * math.sin(-0.65),
    );
    final nodeB = Offset(
      center.dx + 184 * math.cos(2.35),
      center.dy + 184 * math.sin(2.35),
    );
    canvas.drawCircle(
      nodeA,
      3.5,
      Paint()..color = AppColors.primary.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      nodeB,
      3.5,
      Paint()..color = AppColors.secondaryContainer.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
