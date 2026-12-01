import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for TrackLine Telematics (light + dark).
///
/// Accessed via `AppColors.of(context)` or `Theme.of(context).extension<AppColors>()`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brightness,
    required this.surface,
    required this.surfaceBright,
    required this.surfaceDim,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.mutedText,
    required this.outline,
    required this.outlineVariant,
    required this.border,
    required this.divider,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.primaryFixed,
    required this.primaryFixedDim,
    required this.onPrimaryFixed,
    required this.onPrimaryFixedVariant,
    required this.liveTint,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.secondaryFixed,
    required this.onSecondaryFixed,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryFixed,
    required this.warningBg,
    required this.onTertiaryFixed,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.errorTint,
    required this.shadowColor,
  });

  final Brightness brightness;
  final Color surface;
  final Color surfaceBright;
  final Color surfaceDim;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color inverseSurface;
  final Color inverseOnSurface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color mutedText;
  final Color outline;
  final Color outlineVariant;
  final Color border;
  final Color divider;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color primaryFixed;
  final Color primaryFixedDim;
  final Color onPrimaryFixed;
  final Color onPrimaryFixedVariant;
  final Color liveTint;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color secondaryFixed;
  final Color onSecondaryFixed;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryFixed;
  final Color warningBg;
  final Color onTertiaryFixed;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color errorTint;
  final Color shadowColor;

  static const AppColors light = AppColors(
    brightness: Brightness.light,
    surface: Color(0xFFF8F9FF),
    surfaceBright: Color(0xFFF8F9FF),
    surfaceDim: Color(0xFFCBDBF5),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEFF4FF),
    surfaceContainer: Color(0xFFE5EEFF),
    surfaceContainerHigh: Color(0xFFDCE9FF),
    surfaceContainerHighest: Color(0xFFD3E4FE),
    inverseSurface: Color(0xFF213145),
    inverseOnSurface: Color(0xFFEAF1FF),
    onSurface: Color(0xFF0B1C30),
    onSurfaceVariant: Color(0xFF3D4A43),
    mutedText: Color(0xFF6D7A73),
    outline: Color(0xFF6D7A73),
    outlineVariant: Color(0xFFBCCAC2),
    border: Color(0xFFE2E8F0),
    divider: Color(0xFFEAEFF5),
    primary: Color(0xFF006C51),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF00A67E),
    onPrimaryContainer: Color(0xFFFFFFFF),
    primaryFixed: Color(0xFF7AF9CC),
    primaryFixedDim: Color(0xFF5BDCB0),
    onPrimaryFixed: Color(0xFF002116),
    onPrimaryFixedVariant: Color(0xFF00513C),
    liveTint: Color(0xFFE3F6EF),
    secondary: Color(0xFF003FE1),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFF2F5BFF),
    onSecondaryContainer: Color(0xFFEFEFFF),
    secondaryFixed: Color(0xFFDDE1FF),
    onSecondaryFixed: Color(0xFF001356),
    tertiary: Color(0xFF8A5100),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryFixed: Color(0xFFFFDCBD),
    warningBg: Color(0xFFFFF4DC),
    onTertiaryFixed: Color(0xFF2C1600),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    errorTint: Color(0xFFFFE8EB),
    shadowColor: Color(0x140B1220),
  );

  static const AppColors dark = AppColors(
    brightness: Brightness.dark,
    surface: Color(0xFF0A0F1A),
    surfaceBright: Color(0xFF111827),
    surfaceDim: Color(0xFF060A12),
    surfaceContainerLowest: Color(0xFF111827),
    surfaceContainerLow: Color(0xFF161F33),
    surfaceContainer: Color(0xFF1B263B),
    surfaceContainerHigh: Color(0xFF22304A),
    surfaceContainerHighest: Color(0xFF2A3957),
    inverseSurface: Color(0xFFEDF0FF),
    inverseOnSurface: Color(0xFF0B1C30),
    onSurface: Color(0xFFF1F5FB),
    onSurfaceVariant: Color(0xFF9AA8C2),
    mutedText: Color(0xFF7B8AA6),
    outline: Color(0xFF7B8AA6),
    outlineVariant: Color(0xFF243049),
    border: Color(0xFF243049),
    divider: Color(0xFF1E293B),
    primary: Color(0xFF2EE6A6),
    onPrimary: Color(0xFF002116),
    primaryContainer: Color(0xFF00A67E),
    onPrimaryContainer: Color(0xFFF5FFF8),
    primaryFixed: Color(0xFF00513C),
    primaryFixedDim: Color(0xFF2EE6A6),
    onPrimaryFixed: Color(0xFF7AF9CC),
    onPrimaryFixedVariant: Color(0xFF7AF9CC),
    liveTint: Color(0xFF0B3529),
    secondary: Color(0xFF6E95FF),
    onSecondary: Color(0xFF001356),
    secondaryContainer: Color(0xFF2F5BFF),
    onSecondaryContainer: Color(0xFFEFEFFF),
    secondaryFixed: Color(0xFF18295E),
    onSecondaryFixed: Color(0xFFDDE1FF),
    tertiary: Color(0xFFFFB86D),
    onTertiary: Color(0xFF2C1600),
    tertiaryFixed: Color(0xFF4A2B05),
    warningBg: Color(0xFF3A2506),
    onTertiaryFixed: Color(0xFFFFDCBD),
    error: Color(0xFFFF6B78),
    onError: Color(0xFF4D0008),
    errorContainer: Color(0xFF5C1118),
    onErrorContainer: Color(0xFFFFDAD6),
    errorTint: Color(0xFF3D0E14),
    shadowColor: Color(0x52000000),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).extension<AppColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  AppColors copyWith({
    Brightness? brightness,
    Color? surface,
    Color? surfaceBright,
    Color? surfaceDim,
    Color? surfaceContainerLowest,
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? surfaceContainerHighest,
    Color? inverseSurface,
    Color? inverseOnSurface,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? mutedText,
    Color? outline,
    Color? outlineVariant,
    Color? border,
    Color? divider,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? primaryFixed,
    Color? primaryFixedDim,
    Color? onPrimaryFixed,
    Color? onPrimaryFixedVariant,
    Color? liveTint,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? secondaryFixed,
    Color? onSecondaryFixed,
    Color? tertiary,
    Color? onTertiary,
    Color? tertiaryFixed,
    Color? warningBg,
    Color? onTertiaryFixed,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? errorTint,
    Color? shadowColor,
  }) {
    return AppColors(
      brightness: brightness ?? this.brightness,
      surface: surface ?? this.surface,
      surfaceBright: surfaceBright ?? this.surfaceBright,
      surfaceDim: surfaceDim ?? this.surfaceDim,
      surfaceContainerLowest:
          surfaceContainerLowest ?? this.surfaceContainerLowest,
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      inverseOnSurface: inverseOnSurface ?? this.inverseOnSurface,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      mutedText: mutedText ?? this.mutedText,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      primaryFixed: primaryFixed ?? this.primaryFixed,
      primaryFixedDim: primaryFixedDim ?? this.primaryFixedDim,
      onPrimaryFixed: onPrimaryFixed ?? this.onPrimaryFixed,
      onPrimaryFixedVariant:
          onPrimaryFixedVariant ?? this.onPrimaryFixedVariant,
      liveTint: liveTint ?? this.liveTint,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      secondaryFixed: secondaryFixed ?? this.secondaryFixed,
      onSecondaryFixed: onSecondaryFixed ?? this.onSecondaryFixed,
      tertiary: tertiary ?? this.tertiary,
      onTertiary: onTertiary ?? this.onTertiary,
      tertiaryFixed: tertiaryFixed ?? this.tertiaryFixed,
      warningBg: warningBg ?? this.warningBg,
      onTertiaryFixed: onTertiaryFixed ?? this.onTertiaryFixed,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      errorTint: errorTint ?? this.errorTint,
      shadowColor: shadowColor ?? this.shadowColor,
    );
  }

  @override
  AppColors lerp(covariant ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceBright: Color.lerp(surfaceBright, other.surfaceBright, t)!,
      surfaceDim: Color.lerp(surfaceDim, other.surfaceDim, t)!,
      surfaceContainerLowest:
          Color.lerp(surfaceContainerLowest, other.surfaceContainerLowest, t)!,
      surfaceContainerLow:
          Color.lerp(surfaceContainerLow, other.surfaceContainerLow, t)!,
      surfaceContainer:
          Color.lerp(surfaceContainer, other.surfaceContainer, t)!,
      surfaceContainerHigh:
          Color.lerp(surfaceContainerHigh, other.surfaceContainerHigh, t)!,
      surfaceContainerHighest: Color.lerp(
          surfaceContainerHighest, other.surfaceContainerHighest, t)!,
      inverseSurface: Color.lerp(inverseSurface, other.inverseSurface, t)!,
      inverseOnSurface:
          Color.lerp(inverseOnSurface, other.inverseOnSurface, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant:
          Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t)!,
      primaryFixed: Color.lerp(primaryFixed, other.primaryFixed, t)!,
      primaryFixedDim: Color.lerp(primaryFixedDim, other.primaryFixedDim, t)!,
      onPrimaryFixed: Color.lerp(onPrimaryFixed, other.onPrimaryFixed, t)!,
      onPrimaryFixedVariant:
          Color.lerp(onPrimaryFixedVariant, other.onPrimaryFixedVariant, t)!,
      liveTint: Color.lerp(liveTint, other.liveTint, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      secondaryContainer:
          Color.lerp(secondaryContainer, other.secondaryContainer, t)!,
      onSecondaryContainer:
          Color.lerp(onSecondaryContainer, other.onSecondaryContainer, t)!,
      secondaryFixed: Color.lerp(secondaryFixed, other.secondaryFixed, t)!,
      onSecondaryFixed:
          Color.lerp(onSecondaryFixed, other.onSecondaryFixed, t)!,
      tertiary: Color.lerp(tertiary, other.tertiary, t)!,
      onTertiary: Color.lerp(onTertiary, other.onTertiary, t)!,
      tertiaryFixed: Color.lerp(tertiaryFixed, other.tertiaryFixed, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      onTertiaryFixed: Color.lerp(onTertiaryFixed, other.onTertiaryFixed, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      onErrorContainer:
          Color.lerp(onErrorContainer, other.onErrorContainer, t)!,
      errorTint: Color.lerp(errorTint, other.errorTint, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
    );
  }
}
