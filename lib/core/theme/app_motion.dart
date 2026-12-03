import 'package:material_ui/material_ui.dart';

/// Motion tokens from DESIGN.md. Use these instead of literal durations.
/// When the system requests reduced motion, callers use [Duration.zero].
abstract final class AppMotion {
  /// Card reveal: slide and fade in (200 to 300 ms, ease-out).
  static const Duration reveal = Duration(milliseconds: 250);

  /// Skip: current card slides off, next card slides in (200 to 300 ms).
  static const Duration skip = Duration(milliseconds: 250);

  static const Curve curve = Curves.easeOut;

  /// Starting offset for the reveal slide (a short upward move).
  static const Offset revealOffset = Offset(0, 0.08);
}
