import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../quests/domain/quest_attributes.dart';

/// Original illustration drawn in code, one scene per quest category:
/// hills and a trail for explore, a cosy room for anywhere. [variant]
/// shifts the palette and a few shapes so neighbouring cards differ.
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

  @override
  Widget build(BuildContext context) {
    final CustomPainter painter = switch (category) {
      QuestCategory.explore => _ExplorePainter(variant: variant),
      QuestCategory.anywhere => _AnywherePainter(variant: variant),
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

class _AnywherePainter extends CustomPainter {
  const _AnywherePainter({required this.variant});

  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final warm = variant.isEven;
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

    canvas.drawRect(
      Offset.zero & size,
      fill(warm ? AppColors.peach : AppColors.lavender),
    );
    // Floor.
    canvas.drawRect(
      Rect.fromLTRB(0, h * 0.78, w, h),
      fill(warm ? AppColors.sand : AppColors.periwinkle),
    );
    // Window with a sun or moon.
    canvas.drawRRect(rrect(0.1, 0.14, 0.38, 0.6, 10), fill(AppColors.ink));
    canvas.drawRRect(rrect(0.115, 0.18, 0.365, 0.56, 7), fill(AppColors.paper));
    canvas.drawCircle(
      Offset(w * 0.27, h * 0.33),
      h * 0.09,
      fill(warm ? AppColors.tangerine : AppColors.periwinkle),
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
    final sofa = warm ? AppColors.cobalt : AppColors.hero;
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
        fill(warm ? AppColors.cobalt : AppColors.tangerine),
      );
    }
  }

  @override
  bool shouldRepaint(_AnywherePainter oldDelegate) =>
      oldDelegate.variant != variant;
}
