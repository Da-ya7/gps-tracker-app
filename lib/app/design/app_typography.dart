import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typography tokens using Plus Jakarta Sans, Inter, and JetBrains Mono.
abstract final class AppTypography {
  static void _configureFontsForRuntime() {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('TestWidgetsFlutterBinding')) {
      GoogleFonts.config.allowRuntimeFetching = false;
    }
  }

  static TextTheme textTheme(AppColors colors) {
    _configureFontsForRuntime();

    return TextTheme(
      displayLarge: GoogleFonts.plusJakartaSans(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
        height: 44 / 36,
        color: colors.onSurface,
      ),
      headlineLarge: GoogleFonts.plusJakartaSans(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 34 / 28,
        color: colors.onSurface,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 28 / 22,
        color: colors.onSurface,
      ),
      headlineSmall: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 24 / 18,
        color: colors.onSurface,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 22 / 17,
        color: colors.onSurface,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.05,
        height: 20 / 14,
        color: colors.onSurface,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.05,
        height: 18 / 13,
        color: colors.onSurface,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.15,
        height: 24 / 16,
        color: colors.onSurface,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.08,
        height: 20 / 14,
        color: colors.onSurfaceVariant,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        color: colors.mutedText,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: colors.onSurface,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: colors.onSurfaceVariant,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        height: 14 / 11,
        color: colors.mutedText,
      ),
    );
  }

  /// Monospaced telemetry typography with tabular figures for speeds,
  /// coordinates, timestamps, and unit identifiers.
  static TextStyle telemetry({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? height,
    double letterSpacing = -0.2,
  }) {
    _configureFontsForRuntime();
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle heroSpeed(BuildContext context) {
    _configureFontsForRuntime();
    final colors = AppColors.of(context);
    return GoogleFonts.plusJakartaSans(
      fontSize: 44,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.4,
      height: 1.0,
      color: colors.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle labelCaps(BuildContext context, {Color? color}) {
    _configureFontsForRuntime();
    final colors = AppColors.of(context);
    return GoogleFonts.inter(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.65,
      height: 14 / 11,
      color: color ?? colors.mutedText,
    );
  }
}
