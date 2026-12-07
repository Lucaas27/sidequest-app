import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/market/market.dart';
import '../../../core/market/market_format.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';

/// Google Maps key, supplied at build time with
/// `--dart-define=MAPS_API_KEY=...`. It is never committed. Empty means the
/// app draws [FallbackMapSurface] instead of loading Google tiles.
const String mapsApiKey = String.fromEnvironment('MAPS_API_KEY');

/// Price label on a pin: "Free" or "£42", or null when the price is unknown.
/// Same format as the price line, so a pin and its card agree.
String? pinLabel(Activity a) {
  final from = a.price.from;
  if (a.price.isFree) return 'Free';
  if (from == null) return null;
  return formatMoney(from, currency: a.price.currency);
}

/// Builds the map behind the pins. Tests and the key-less app use the
/// fallback; a real key swaps in Google Maps.
typedef MapSurfaceBuilder = Widget Function(
  BuildContext context,
  List<Activity> all,
  List<Activity> visible,
  String? selectedId,
  ValueChanged<String> onSelect,
);

Widget defaultMapSurface(
  BuildContext context,
  List<Activity> all,
  List<Activity> visible,
  String? selectedId,
  ValueChanged<String> onSelect,
) => mapsApiKey.isEmpty
    ? FallbackMapSurface(
        all: all,
        visible: visible,
        selectedId: selectedId,
        onSelect: onSelect,
      )
    : GoogleMapSurface(
        visible: visible,
        selectedId: selectedId,
        onSelect: onSelect,
      );

/// Map-like surface without any network: a faint street grid with the pins
/// placed from the activity coordinates.
class FallbackMapSurface extends StatelessWidget {
  const FallbackMapSurface({
    required this.all,
    required this.visible,
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final List<Activity> all;
  final List<Activity> visible;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  // Keeps pins clear of the controls and the bottom card.
  static const double _side = 56;
  static const double _top = 32;
  static const double _bottom = 220;
  static const double _pinHeight = 44;

  static double _min(Iterable<double> v) =>
      v.isEmpty ? 0 : v.reduce((a, b) => a < b ? a : b);
  static double _max(Iterable<double> v) =>
      v.isEmpty ? 0 : v.reduce((a, b) => a > b ? a : b);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Bounds come from every activity so pins don't move when filtering.
    final minLat = _min(all.map((a) => a.latitude));
    final maxLat = _max(all.map((a) => a.latitude));
    final minLng = _min(all.map((a) => a.longitude));
    final maxLng = _max(all.map((a) => a.longitude));
    // Selected pin is drawn last so it stays on top.
    final ordered = [
      for (final a in visible)
        if (a.id != selectedId) a,
      for (final a in visible)
        if (a.id == selectedId) a,
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 2 * _side).clamp(1.0, double.infinity);
        final h = (box.maxHeight - _top - _bottom).clamp(1.0, double.infinity);
        double fx(double lng) =>
            maxLng == minLng ? 0.5 : (lng - minLng) / (maxLng - minLng);
        double fy(double lat) =>
            maxLat == minLat ? 0.5 : (maxLat - lat) / (maxLat - minLat);
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: Semantics(
                label: 'Map of ${launchMarket.city} neighbourhoods',
                child: CustomPaint(
                  painter: _GridPainter(
                    background: scheme.surfaceContainer,
                    line: scheme.outlineVariant,
                  ),
                ),
              ),
            ),
            for (final a in ordered)
              Positioned(
                left: _side + fx(a.longitude) * w,
                top: _top + fy(a.latitude) * h,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, -0.5),
                  child: _PricePin(
                    key: Key('pin-${a.id}'),
                    activity: a,
                    selected: a.id == selectedId,
                    onTap: () => onSelect(a.id),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PricePin extends StatelessWidget {
  const _PricePin({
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
    final free = activity.price.isFree;
    final label = pinLabel(activity);
    final foreground = selected
        ? scheme.surface
        : free
        ? scheme.secondary
        : scheme.onSurface;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label == null ? activity.title : '${activity.title}, $label',
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: FallbackMapSurface._pinHeight,
              minWidth: FallbackMapSurface._pinHeight,
            ),
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1.05 : 1,
                duration: const Duration(milliseconds: 150),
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
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: label == null
                        ? Icon(LucideIcons.mapPin, size: 16, color: foreground)
                        : Text(
                            label,
                            style: AppTypography.mono.copyWith(
                              color: foreground,
                            ),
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

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.background, required this.line});

  final Color background;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final paint = Paint()
      ..color = line.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += 48) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.background != background || old.line != line;
}

/// Real Google Maps tiles. Only built when [mapsApiKey] is set.
class GoogleMapSurface extends StatelessWidget {
  const GoogleMapSurface({
    required this.visible,
    required this.selectedId,
    required this.onSelect,
    super.key,
  });

  final List<Activity> visible;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return gm.GoogleMap(
      initialCameraPosition: const gm.CameraPosition(
        target: gm.LatLng(37.7749, -122.4194),
        zoom: 11.5,
      ),
      zoomControlsEnabled: false,
      myLocationButtonEnabled: false,
      mapToolbarEnabled: false,
      markers: {
        for (final a in visible)
          gm.Marker(
            markerId: gm.MarkerId(a.id),
            position: gm.LatLng(a.latitude, a.longitude),
            zIndexInt: a.id == selectedId ? 1 : 0,
            icon: gm.BitmapDescriptor.defaultMarkerWithHue(
              a.id == selectedId
                  ? gm.BitmapDescriptor.hueRed
                  : gm.BitmapDescriptor.hueAzure,
            ),
            infoWindow: gm.InfoWindow(title: pinLabel(a)),
            onTap: () => onSelect(a.id),
          ),
      },
    );
  }
}
