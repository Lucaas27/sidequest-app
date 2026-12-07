import 'package:material_ui/material_ui.dart';

/// The Sidequest Loop mark, drawn from design/brand/sidequest-loop.svg
/// (40x40 viewBox).
class LoopMark extends StatelessWidget {
  const LoopMark({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sidequest logo',
      image: true,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: const LoopMarkPainter(),
        ),
      ),
    );
  }
}

/// Paints the Loop mark into a square of any size. Set [tile] to false to draw
/// only the sun and the route, for use on a background that already has the
/// cobalt tile colour (the app icon).
class LoopMarkPainter extends CustomPainter {
  const LoopMarkPainter({this.tile = true});

  /// Brand colours from design/brand/sidequest-loop.svg.
  static const Color tileColor = Color(0xFF3548EB);
  static const Color sunColor = Color(0xFFFF7846);
  static const Color routeColor = Color(0xFFFFF9EF);

  final bool tile;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 40);

    if (tile) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 40, 40),
          const Radius.circular(14),
        ),
        Paint()..color = tileColor,
      );
    }
    canvas.drawCircle(const Offset(29, 11), 7, Paint()..color = sunColor);

    final path = Path()
      ..moveTo(8, 30)
      ..cubicTo(8, 21, 17, 25, 19, 19)
      ..cubicTo(21, 13, 15, 11, 13, 14)
      ..cubicTo(11, 17, 15, 24, 22, 23)
      ..cubicTo(29, 22, 29, 17, 29, 14);
    canvas.drawPath(
      path,
      Paint()
        ..color = routeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(const Offset(8, 30), 2.6, Paint()..color = routeColor);
  }

  @override
  bool shouldRepaint(LoopMarkPainter oldDelegate) => tile != oldDelegate.tile;
}
