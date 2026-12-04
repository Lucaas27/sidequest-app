import 'package:material_ui/material_ui.dart';

/// Type scale from DESIGN.md: DM Sans for headings, Hanken Grotesk for body
/// and labels, DM Mono for times and prices.
abstract final class AppTypography {
  static const String headingFamily = 'DMSans';
  static const String bodyFamily = 'HankenGrotesk';
  static const String monoFamily = 'DMMono';

  static const TextStyle mono = TextStyle(
    fontFamily: monoFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
  );

  static final TextTheme textTheme = TextTheme(
    displayLarge: _heading(36, 42, FontWeight.w700),
    displayMedium: _heading(28, 34, FontWeight.w700),
    headlineLarge: _heading(24, 30, FontWeight.w700),
    headlineMedium: _heading(20, 26, FontWeight.w700),
    titleLarge: _heading(18, 24, FontWeight.w600),
    titleMedium: _heading(16, 22, FontWeight.w600),
    bodyLarge: _body(16, 24, FontWeight.w400),
    bodyMedium: _body(14, 20, FontWeight.w400),
    bodySmall: _body(12, 16, FontWeight.w400),
    labelLarge: _body(14, 20, FontWeight.w600),
    labelMedium: _body(12, 16, FontWeight.w600),
    labelSmall: _body(11, 14, FontWeight.w600),
  );
}

TextStyle _heading(double size, double line, FontWeight weight) => TextStyle(
  fontFamily: AppTypography.headingFamily,
  fontSize: size,
  height: line / size,
  fontWeight: weight,
);

TextStyle _body(double size, double line, FontWeight weight) => TextStyle(
  fontFamily: AppTypography.bodyFamily,
  fontSize: size,
  height: line / size,
  fontWeight: weight,
);
