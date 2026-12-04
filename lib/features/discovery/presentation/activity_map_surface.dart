import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';
import 'activity_format.dart';

/// Price on a pin: "$42", or "Free" when the price is 0.
String pinPriceLabel(Activity activity) =>
    activity.priceDollars == 0 ? 'Free' : '\$${formatPrice(activity)}';

/// The map area of the Map Explorer. It shows one pin per activity and
/// reports taps through [onSelect]. [padding] is space the screen covers with
/// its own controls, so pins stay clear of it.
abstract class ActivityMapSurface extends StatelessWidget {
  const ActivityMapSurface({
    required this.activities,
    required this.selectedId,
    required this.onSelect,
    required this.padding,
    super.key,
  });

  final List<Activity> activities;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final EdgeInsets padding;
}

/// Builds the surface the screen shows.
typedef ActivityMapSurfaceBuilder = ActivityMapSurface Function({
  required List<Activity> activities,
  required String? selectedId,
  required ValueChanged<String> onSelect,
  required EdgeInsets padding,
});

/// A price pin. At least 44 px tall and wide to tap.
class MapPricePin extends StatelessWidget {
  const MapPricePin({
    required this.activity,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Activity activity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final free = activity.priceDollars == 0;
    final price = pinPriceLabel(activity);
    final textColor = selected
        ? scheme.surface
        : free
        ? scheme.secondary
        : scheme.onSurface;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: '${activity.title}, $price',
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Center(
              child: Transform.scale(
                scale: selected ? 1.05 : 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.onSurface
                        : scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x2 + AppSpacing.x1,
                      vertical: AppSpacing.x1 + 2,
                    ),
                    child: Text(
                      price,
                      style: AppTypography.mono.copyWith(color: textColor),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pure Flutter stand-in for a real map. A stylised backdrop from tokens, with
/// pins placed from the coordinates. No plugin, no network.
class FallbackMapSurface extends ActivityMapSurface {
  const FallbackMapSurface({
    required super.activities,
    required super.selectedId,
    required super.onSelect,
    required super.padding,
    super.key,
  });

  static const double _pinWidth = 64;
  static const double _pinHeight = 44;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final left = padding.left + _pinWidth / 2 + AppSpacing.x2;
        final right =
            box.maxWidth - padding.right - _pinWidth / 2 - AppSpacing.x2;
        final top = padding.top + _pinHeight / 2 + AppSpacing.x2;
        final bottom =
            box.maxHeight - padding.bottom - _pinHeight / 2 - AppSpacing.x2;
        final lats = [for (final a in activities) a.latitude];
        final lons = [for (final a in activities) a.longitude];
        final minLat = lats.isEmpty ? 0.0 : lats.reduce(math.min);
        final maxLat = lats.isEmpty ? 0.0 : lats.reduce(math.max);
        final minLon = lons.isEmpty ? 0.0 : lons.reduce(math.min);
        final maxLon = lons.isEmpty ? 0.0 : lons.reduce(math.max);

        Offset place(Activity a) {
          final w = math.max(0.0, right - left);
          final h = math.max(0.0, bottom - top);
          final fx = maxLon == minLon
              ? 0.5
              : (a.longitude - minLon) / (maxLon - minLon);
          final fy = maxLat == minLat
              ? 0.5
              : (maxLat - a.latitude) / (maxLat - minLat);
          return Offset(left + fx * w, top + fy * h);
        }

        // The selected pin is painted last, so it sits on top.
        final ordered = [
          for (final a in activities)
            if (a.id != selectedId) a,
          for (final a in activities)
            if (a.id == selectedId) a,
        ];
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _FallbackMapPainter(
                  base: scheme.surfaceContainer,
                  street: scheme.surfaceContainerLowest,
                  water: scheme.secondaryContainer.withValues(alpha: 0.5),
                ),
              ),
            ),
            for (final a in ordered)
              Positioned(
                left: place(a).dx - _pinWidth / 2,
                top: place(a).dy - _pinHeight / 2,
                width: _pinWidth,
                height: _pinHeight,
                child: MapPricePin(
                  key: Key('pin-${a.id}'),
                  activity: a,
                  selected: a.id == selectedId,
                  onTap: () => onSelect(a.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FallbackMapPainter extends CustomPainter {
  const _FallbackMapPainter({
    required this.base,
    required this.street,
    required this.water,
  });

  final Color base;
  final Color street;
  final Color water;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.62)
        ..quadraticBezierTo(w * 0.25, h * 0.55, w * 0.3, h * 0.8)
        ..quadraticBezierTo(w * 0.32, h * 0.95, w * 0.2, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = water,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.7, 0)
        ..quadraticBezierTo(w * 0.85, h * 0.08, w, h * 0.06)
        ..lineTo(w, 0)
        ..close(),
      Paint()..color = water,
    );
    final line = Paint()
      ..color = street
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, h * 0.3),
      Offset(w, h * 0.22),
      line..strokeWidth = 10,
    );
    canvas.drawLine(
      Offset(w * 0.35, 0),
      Offset(w * 0.5, h),
      line..strokeWidth = 8,
    );
    canvas.drawLine(
      Offset(w * 0.78, 0),
      Offset(w * 0.68, h),
      line..strokeWidth = 6,
    );
    canvas.drawLine(
      Offset(0, h * 0.5),
      Offset(w, h * 0.58),
      line..strokeWidth = 5,
    );
    canvas.drawLine(
      Offset(w * 0.12, h * 0.1),
      Offset(w * 0.9, h * 0.85),
      line..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_FallbackMapPainter old) =>
      old.base != base || old.street != street || old.water != water;
}
