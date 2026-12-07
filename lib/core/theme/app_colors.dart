import 'package:material_ui/material_ui.dart';

/// Stitch "VibeSpot" light tokens from DESIGN.md.
abstract final class AppColors {
  static const Color primary = Color(0xFFB6201B);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFD93B30);
  static const Color secondary = Color(0xFF006A63);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFF99EFE5);
  static const Color tertiary = Color(0xFF006583);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFFFF8F7);
  static const Color surface = Color(0xFFFFF8F7);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFFFF0EE);
  static const Color surfaceContainer = Color(0xFFFFE9E6);
  static const Color onSurface = Color(0xFF271816);
  static const Color onSurfaceVariant = Color(0xFF5B403D);
  static const Color outline = Color(0xFF8F706B);
  static const Color outlineVariant = Color(0xFFE3BEB9);
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
}

/// Stitch "VibeSpot" dark tokens from DESIGN.md (the "Discovery Feed (Dark)"
/// screen).
abstract final class AppDarkColors {
  static const Color primary = Color(0xFFFFB4AA);
  static const Color onPrimary = Color(0xFF690003);
  static const Color primaryContainer = Color(0xFFD93B30);
  static const Color onPrimaryContainer = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF80D5CB);
  static const Color onSecondary = Color(0xFF003733);
  static const Color secondaryContainer = Color(0xFF007068);
  static const Color onSecondaryContainer = Color(0xFF9AF0E5);
  static const Color tertiary = Color(0xFF77D2F9);
  static const Color onTertiary = Color(0xFF003546);
  static const Color background = Color(0xFF1E100E);
  static const Color surface = Color(0xFF1E100E);

  /// The app's elevated-card role. The dark screen draws cards, the search
  /// bar and the bottom bar on Stitch's `surface-container-low`.
  static const Color surfaceContainerLowest = Color(0xFF271816);
  static const Color surfaceContainerLow = Color(0xFF271816);
  static const Color surfaceContainer = Color(0xFF2B1C1A);
  static const Color surfaceContainerHigh = Color(0xFF372624);
  static const Color surfaceContainerHighest = Color(0xFF42302E);
  static const Color onSurface = Color(0xFFF9DCD8);
  static const Color onSurfaceVariant = Color(0xFFE3BEB9);
  static const Color outline = Color(0xFFAA8984);
  static const Color outlineVariant = Color(0xFF5B403D);
  static const Color inverseSurface = Color(0xFFF9DCD8);
  static const Color onInverseSurface = Color(0xFF3D2C2A);
  static const Color inversePrimary = Color(0xFFB7211B);
  static const Color error = Color(0xFFFFB4AB);
  static const Color onError = Color(0xFF690005);
}
