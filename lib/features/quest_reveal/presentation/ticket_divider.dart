import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Perforated divider with notches at both ends. Notches use the page
/// colour, so they read as cut-outs in the card.
class TicketDivider extends StatelessWidget {
  const TicketDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: AppSpacing.ticketNotchRadius * 2,
      child: CustomPaint(painter: _TicketDividerPainter()),
    );
  }
}

class _TicketDividerPainter extends CustomPainter {
  const _TicketDividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const notch = AppSpacing.ticketNotchRadius;
    final centreY = size.height / 2;
    final end = size.width - notch;

    final linePaint = Paint()
      ..color = AppColors.charcoal
      ..strokeWidth = AppSpacing.outlineWidth
      ..style = PaintingStyle.stroke;

    var x = notch;
    while (x < end) {
      final dashEnd = x + AppSpacing.ticketDash > end
          ? end
          : x + AppSpacing.ticketDash;
      canvas.drawLine(Offset(x, centreY), Offset(dashEnd, centreY), linePaint);
      x = dashEnd + AppSpacing.ticketGap;
    }

    final notchPaint = Paint()..color = AppColors.offWhite;
    canvas.drawCircle(Offset(0, centreY), notch, notchPaint);
    canvas.drawCircle(Offset(size.width, centreY), notch, notchPaint);
  }

  @override
  bool shouldRepaint(_TicketDividerPainter oldDelegate) => false;
}
