import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../quests/domain/quest_attributes.dart';

/// Original illustration drawn in code, one scene per quest category:
/// hills and a trail for explore, a room for anywhere. For anywhere, [variant]
/// picks the room (0 film night, 1 kitchen, 2 tidy-up), each with its own
/// layout and props. Explore only flips its composition.
class QuestIllustration extends StatelessWidget {
  const QuestIllustration({
    required this.category,
    this.variant = 0,
    this.height = 128,
    super.key,
  });

  final QuestCategory category;
  final int variant;
  final double height;

  /// Room variant for a quest, so a card and its Reveal hero match.
  static int variantFor(String questId) => switch (questId) {
    'anywhere-blind-recipe' => 1,
    'anywhere-ten-minute-sprint' => 2,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final CustomPainter painter = switch (category) {
      QuestCategory.explore => _ExplorePainter(variant: variant),
      QuestCategory.anywhere => _roomPainter(variant),
    };
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: painter),
      ),
    );
  }
}

/// Painter for the anywhere room chosen by [variant].
@visibleForTesting
CustomPainter roomPainterFor(int variant) => _roomPainter(variant);

CustomPainter _roomPainter(int variant) => switch (variant % 3) {
  1 => const _KitchenPainter(),
  2 => const _TidyPainter(),
  _ => const _FilmRoomPainter(),
};

Path _polygon(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

class _ExplorePainter extends CustomPainter {
  const _ExplorePainter({required this.variant});

  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final flip = variant.isOdd;
    double x(double f) => (flip ? 1 - f : f) * w;
    Paint fill(Color color) => Paint()..color = color;

    canvas.drawRect(Offset.zero & size, fill(AppColors.periwinkle));
    canvas.drawCircle(
      Offset(x(0.74), h * 0.3),
      h * 0.16,
      fill(AppColors.peach),
    );
    canvas.drawCircle(
      Offset(x(0.74), h * 0.3),
      h * 0.1,
      fill(AppColors.tangerine),
    );
    // Far peaks.
    canvas.drawPath(
      _polygon([
        Offset(0, h * 0.75),
        Offset(x(0.2), h * 0.28),
        Offset(x(0.42), h * 0.62),
        Offset(x(0.58), h * 0.38),
        Offset(x(0.85), h * 0.75),
        Offset(x(1), h * 0.75),
        Offset(x(1), h),
        Offset(0, h),
      ]),
      fill(AppColors.hero),
    );
    // Snow cap on the tallest peak.
    canvas.drawPath(
      _polygon([
        Offset(x(0.2), h * 0.28),
        Offset(x(0.15), h * 0.4),
        Offset(x(0.2), h * 0.37),
        Offset(x(0.25), h * 0.41),
      ]),
      fill(AppColors.paper),
    );
    // Near hill.
    final hill = Path()
      ..moveTo(0, h * 0.82)
      ..quadraticBezierTo(x(0.3), h * 0.58, x(0.62), h * 0.78)
      ..quadraticBezierTo(x(0.85), h * 0.9, x(1), h * 0.74)
      ..lineTo(x(1), h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, fill(AppColors.cobalt));
    // Trail up the hill.
    final trail = Path()
      ..moveTo(x(0.46), h)
      ..quadraticBezierTo(x(0.5), h * 0.84, x(0.34), h * 0.74)
      ..quadraticBezierTo(x(0.3), h * 0.7, x(0.33), h * 0.67)
      ..quadraticBezierTo(x(0.4), h * 0.78, x(0.58), h * 0.88)
      ..quadraticBezierTo(x(0.6), h * 0.95, x(0.62), h)
      ..close();
    canvas.drawPath(trail, fill(AppColors.sand));
    // Flag at the top of the trail.
    final pole = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x(0.33), h * 0.67), Offset(x(0.33), h * 0.5), pole);
    canvas.drawPath(
      _polygon([
        Offset(x(0.33), h * 0.5),
        Offset(x(flip ? 0.33 - 0.09 : 0.33 + 0.09), h * 0.545),
        Offset(x(0.33), h * 0.59),
      ]),
      fill(AppColors.tangerine),
    );
  }

  @override
  bool shouldRepaint(_ExplorePainter oldDelegate) =>
      oldDelegate.variant != variant;
}

class _FilmRoomPainter extends CustomPainter {
  const _FilmRoomPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint fill(Color color) => Paint()..color = color;
    RRect rrect(double l, double t, double r, double b, double radius) {
      return RRect.fromLTRBR(
        l * w,
        t * h,
        r * w,
        b * h,
        Radius.circular(radius),
      );
    }

    canvas.drawRect(Offset.zero & size, fill(AppColors.peach));
    // Floor.
    canvas.drawRect(Rect.fromLTRB(0, h * 0.78, w, h), fill(AppColors.sand));
    // Window with a sun or moon.
    canvas.drawRRect(rrect(0.1, 0.14, 0.38, 0.6, 10), fill(AppColors.ink));
    canvas.drawRRect(rrect(0.115, 0.18, 0.365, 0.56, 7), fill(AppColors.paper));
    canvas.drawCircle(
      Offset(w * 0.27, h * 0.33),
      h * 0.09,
      fill(AppColors.tangerine),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, h * 0.18, w * 0.006, h * 0.38),
      fill(AppColors.ink),
    );
    // String lights.
    final cord = Path()
      ..moveTo(w * 0.45, h * 0.08)
      ..quadraticBezierTo(w * 0.7, h * 0.3, w * 0.97, h * 0.1);
    canvas.drawPath(
      cord,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    for (var i = 0; i < 5; i++) {
      final t = (i + 0.5) / 5;
      final px = w * (0.45 + 0.52 * t);
      final py = h * (0.08 + 0.4 * t * (1 - t) + 0.02 * t);
      canvas.drawCircle(
        Offset(px, py + 5),
        4.5,
        fill(i.isEven ? AppColors.tangerine : AppColors.cobalt),
      );
    }
    // Sofa: back, seat and arms.
    const sofa = AppColors.cobalt;
    canvas.drawRRect(rrect(0.34, 0.5, 0.94, 0.8, 14), fill(sofa));
    canvas.drawRRect(rrect(0.3, 0.62, 0.4, 0.86, 10), fill(sofa));
    canvas.drawRRect(rrect(0.88, 0.62, 0.98, 0.86, 10), fill(sofa));
    canvas.drawRRect(rrect(0.4, 0.6, 0.88, 0.84, 8), fill(AppColors.hero));
    // Cushions.
    canvas.drawRRect(
      rrect(0.45, 0.46, 0.57, 0.64, 8),
      fill(AppColors.tangerine),
    );
    canvas.drawRRect(rrect(0.6, 0.5, 0.7, 0.64, 8), fill(AppColors.paper));
    // Legs.
    canvas.drawRect(
      Rect.fromLTRB(w * 0.34, h * 0.86, w * 0.37, h * 0.92),
      fill(AppColors.ink),
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.91, h * 0.86, w * 0.94, h * 0.92),
      fill(AppColors.ink),
    );
    // Plant in a pot.
    canvas.drawRRect(rrect(0.07, 0.7, 0.19, 0.9, 6), fill(AppColors.ink));
    for (final dx in [-0.04, 0.0, 0.04]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * (0.13 + dx), h * 0.62),
          width: w * 0.05,
          height: h * 0.2,
        ),
        fill(AppColors.cobalt),
      );
    }
  }

  @override
  bool shouldRepaint(_FilmRoomPainter oldDelegate) => false;
}

/// Kitchen: shelf with jars, counter, a pot with steam, and a cutting board.
class _KitchenPainter extends CustomPainter {
  const _KitchenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint fill(Color color) => Paint()..color = color;
    RRect rrect(double l, double t, double r, double b, double radius) {
      return RRect.fromLTRBR(
        l * w,
        t * h,
        r * w,
        b * h,
        Radius.circular(radius),
      );
    }

    canvas.drawRect(Offset.zero & size, fill(AppColors.lavender));
    // Counter with a front panel.
    canvas.drawRect(
      Rect.fromLTRB(0, h * 0.68, w, h),
      fill(AppColors.periwinkle),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, h * 0.68, w, h * 0.74),
      fill(AppColors.ink),
    );
    // Wall shelf with jars.
    canvas.drawRect(
      Rect.fromLTRB(w * 0.06, h * 0.36, w * 0.5, h * 0.4),
      fill(AppColors.ink),
    );
    final jars = [
      AppColors.tangerine,
      AppColors.paper,
      AppColors.cobalt,
      AppColors.peach,
    ];
    for (var i = 0; i < jars.length; i++) {
      final l = 0.09 + i * 0.1;
      canvas.drawRRect(rrect(l, 0.16, l + 0.07, 0.36, 5), fill(jars[i]));
    }
    // Cooking pot with a lid and handles.
    canvas.drawRRect(rrect(0.56, 0.4, 0.86, 0.7, 10), fill(AppColors.cobalt));
    canvas.drawRRect(rrect(0.54, 0.35, 0.88, 0.43, 6), fill(AppColors.hero));
    canvas.drawCircle(
      Offset(w * 0.71, h * 0.33),
      h * 0.04,
      fill(AppColors.ink),
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.5, h * 0.48, w * 0.56, h * 0.52),
      fill(AppColors.ink),
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.86, h * 0.48, w * 0.92, h * 0.52),
      fill(AppColors.ink),
    );
    // Steam.
    final steam = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final dx in [0.64, 0.78]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * dx, h * 0.28)
          ..quadraticBezierTo(w * (dx + 0.03), h * 0.2, w * dx, h * 0.13)
          ..quadraticBezierTo(w * (dx - 0.03), h * 0.08, w * dx, h * 0.04),
        steam,
      );
    }
    // Cutting board with a tomato and a carrot.
    canvas.drawRRect(rrect(0.08, 0.76, 0.42, 0.88, 6), fill(AppColors.sand));
    canvas.drawCircle(
      Offset(w * 0.17, h * 0.72),
      h * 0.07,
      fill(AppColors.tangerine),
    );
    canvas.drawPath(
      _polygon([
        Offset(w * 0.24, h * 0.8),
        Offset(w * 0.38, h * 0.78),
        Offset(w * 0.24, h * 0.84),
      ]),
      fill(AppColors.tangerine),
    );
  }

  @override
  bool shouldRepaint(_KitchenPainter oldDelegate) => false;
}

/// Tidy-up: a made bed, a broom, a laundry basket and a shelf, with sparkles.
class _TidyPainter extends CustomPainter {
  const _TidyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint fill(Color color) => Paint()..color = color;
    RRect rrect(double l, double t, double r, double b, double radius) {
      return RRect.fromLTRBR(
        l * w,
        t * h,
        r * w,
        b * h,
        Radius.circular(radius),
      );
    }

    canvas.drawRect(Offset.zero & size, fill(AppColors.sand));
    canvas.drawRect(Rect.fromLTRB(0, h * 0.8, w, h), fill(AppColors.peach));
    // Made bed: headboard, mattress, blanket and pillow.
    canvas.drawRRect(rrect(0.05, 0.3, 0.1, 0.86, 4), fill(AppColors.ink));
    canvas.drawRRect(rrect(0.08, 0.52, 0.62, 0.8, 8), fill(AppColors.paper));
    canvas.drawRRect(rrect(0.24, 0.52, 0.62, 0.8, 8), fill(AppColors.cobalt));
    canvas.drawRRect(
      rrect(0.11, 0.44, 0.24, 0.56, 8),
      fill(AppColors.lavender),
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.08, h * 0.8, w * 0.1, h * 0.88),
      fill(AppColors.ink),
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.6, h * 0.8, w * 0.62, h * 0.88),
      fill(AppColors.ink),
    );
    // Shelf with a row of books.
    canvas.drawRect(
      Rect.fromLTRB(w * 0.16, h * 0.22, w * 0.52, h * 0.25),
      fill(AppColors.ink),
    );
    final books = [
      AppColors.tangerine,
      AppColors.cobalt,
      AppColors.hero,
      AppColors.periwinkle,
    ];
    for (var i = 0; i < books.length; i++) {
      final l = 0.19 + i * 0.07;
      canvas.drawRect(
        Rect.fromLTRB(w * l, h * 0.09, w * (l + 0.05), h * 0.22),
        fill(books[i]),
      );
    }
    // Broom leaning on the wall, with a dust pile.
    final handle = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.78, h * 0.12),
      Offset(w * 0.86, h * 0.78),
      handle,
    );
    canvas.drawPath(
      _polygon([
        Offset(w * 0.82, h * 0.76),
        Offset(w * 0.94, h * 0.78),
        Offset(w * 0.96, h * 0.92),
        Offset(w * 0.8, h * 0.92),
      ]),
      fill(AppColors.tangerine),
    );
    canvas.drawOval(
      Rect.fromLTRB(w * 0.68, h * 0.88, w * 0.78, h * 0.94),
      fill(AppColors.ink),
    );
    // Laundry basket.
    canvas.drawRRect(rrect(0.66, 0.62, 0.78, 0.82, 6), fill(AppColors.hero));
    // Sparkles on the tidy bed.
    for (final c in const [
      Offset(0.4, 0.4),
      Offset(0.52, 0.34),
      Offset(0.3, 0.32),
    ]) {
      final cx = w * c.dx;
      final cy = h * c.dy;
      canvas.drawPath(
        _polygon([
          Offset(cx, cy - 8),
          Offset(cx + 2.5, cy - 2.5),
          Offset(cx + 8, cy),
          Offset(cx + 2.5, cy + 2.5),
          Offset(cx, cy + 8),
          Offset(cx - 2.5, cy + 2.5),
          Offset(cx - 8, cy),
          Offset(cx - 2.5, cy - 2.5),
        ]),
        fill(AppColors.tangerine),
      );
    }
  }

  @override
  bool shouldRepaint(_TidyPainter oldDelegate) => false;
}
