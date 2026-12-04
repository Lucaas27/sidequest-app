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
        child: CustomPaint(size: Size.square(size), painter: _LoopPainter()),
      ),
    );
  }
}

class _LoopPainter extends CustomPainter {
  static const Color _tile = Color(0xFF3548EB);
  static const Color _sun = Color(0xFFFF7846);
  static const Color _route = Color(0xFFFFF9EF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 40);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 40, 40),
        const Radius.circular(14),
      ),
      Paint()..color = _tile,
    );
    canvas.drawCircle(const Offset(29, 11), 7, Paint()..color = _sun);

    final path = Path()
      ..moveTo(8, 30)
      ..cubicTo(8, 21, 17, 25, 19, 19)
      ..cubicTo(21, 13, 15, 11, 13, 14)
      ..cubicTo(11, 17, 15, 24, 22, 23)
      ..cubicTo(29, 22, 29, 17, 29, 14);
    canvas.drawPath(
      path,
      Paint()
        ..color = _route
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(const Offset(8, 30), 2.6, Paint()..color = _route);
  }

  @override
  bool shouldRepaint(_LoopPainter oldDelegate) => false;
}
