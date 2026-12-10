import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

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
  ValueNotifier<GeoPoint> centre,
  void Function(GeoPoint centre, double widthKm, double radiusKm) onMove,
);

Widget defaultMapSurface(
  BuildContext context,
  List<Activity> all,
  List<Activity> visible,
  String? selectedId,
  ValueChanged<String> onSelect,
  ValueNotifier<GeoPoint> centre,
  void Function(GeoPoint, double, double) onMove,
) => mapsApiKey.isEmpty
    ? FallbackMapSurface(
        visible: visible,
        selectedId: selectedId,
        onSelect: onSelect,
        centre: centre,
        onMove: onMove,
      )
    : GoogleMapSurface(
        visible: visible,
        selectedId: selectedId,
        onSelect: onSelect,
        centre: centre,
        onMove: onMove,
      );

/// An interactive, network-free map used for previews and tests.
class FallbackMapSurface extends StatefulWidget {
  const FallbackMapSurface({
    required this.visible,
    required this.selectedId,
    required this.onSelect,
    required this.centre,
    required this.onMove,
    super.key,
  });
  final List<Activity> visible;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final ValueNotifier<GeoPoint> centre;
  final void Function(GeoPoint, double, double) onMove;
  static const double _pinHeight = 44;

  @override
  State<FallbackMapSurface> createState() => _FallbackMapSurfaceState();
}

class _FallbackMapSurfaceState extends State<FallbackMapSurface> {
  static const widthKm = 20.0;
  late GeoPoint point = widget.centre.value;
  @override
  void initState() {
    super.initState();
    widget.centre.addListener(_recenter);
  }

  @override
  void dispose() {
    widget.centre.removeListener(_recenter);
    super.dispose();
  }

  void _recenter() {
    setState(() => point = widget.centre.value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final kmPerPixel = widthKm / box.maxWidth;
        final longitudeKm =
            111.32 *
            math.cos(point.latitude * math.pi / 180).abs().clamp(0.01, 1.0);
        final ordered = [
          ...widget.visible.where((a) => a.id != widget.selectedId),
          ...widget.visible.where((a) => a.id == widget.selectedId),
        ];
        return GestureDetector(
          key: const Key('fallbackMap'),
          onPanUpdate: (d) {
            setState(
              () => point = GeoPoint(
                latitude: (point.latitude + d.delta.dy * kmPerPixel / 111.32)
                    .clamp(-85, 85),
                longitude:
                    (point.longitude - d.delta.dx * kmPerPixel / longitudeKm)
                        .clamp(-180, 180),
              ),
            );
            widget.onMove(
              point,
              widthKm,
              math.sqrt(
                    widthKm * widthKm + math.pow(box.maxHeight * kmPerPixel, 2),
                  ) /
                  2,
            );
          },
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: Semantics(
                  label: 'Map',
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
                  left:
                      box.maxWidth / 2 +
                      (a.longitude - point.longitude) *
                          longitudeKm /
                          kmPerPixel,
                  top:
                      box.maxHeight / 2 -
                      (a.latitude - point.latitude) * 111.32 / kmPerPixel,
                  child: FractionalTranslation(
                    translation: const Offset(-0.5, -0.5),
                    child: _PricePin(
                      key: Key('pin-${a.id}'),
                      activity: a,
                      selected: a.id == widget.selectedId,
                      onTap: () => widget.onSelect(a.id),
                    ),
                  ),
                ),
            ],
          ),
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
class GoogleMapSurface extends StatefulWidget {
  const GoogleMapSurface({
    required this.visible,
    required this.selectedId,
    required this.onSelect,
    required this.centre,
    required this.onMove,
    super.key,
  });
  final List<Activity> visible;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final ValueNotifier<GeoPoint> centre;
  final void Function(GeoPoint, double, double) onMove;
  @override
  State<GoogleMapSurface> createState() => _GoogleMapSurfaceState();
}

class _GoogleMapSurfaceState extends State<GoogleMapSurface> {
  gm.GoogleMapController? controller;
  late GeoPoint point = widget.centre.value;
  @override
  void initState() {
    super.initState();
    widget.centre.addListener(_recenter);
  }

  @override
  void dispose() {
    widget.centre.removeListener(_recenter);
    controller?.dispose();
    super.dispose();
  }

  void _recenter() {
    final p = widget.centre.value;
    controller?.animateCamera(
      gm.CameraUpdate.newLatLng(gm.LatLng(p.latitude, p.longitude)),
    );
  }

  Future<void> _idle() async {
    final c = controller;
    if (c == null) return;
    final bounds = await c.getVisibleRegion();
    if (!mounted) return;
    var longitudeSpan =
        (bounds.northeast.longitude - bounds.southwest.longitude).abs();
    if (longitudeSpan > 180) longitudeSpan = 360 - longitudeSpan;
    final width =
        longitudeSpan * 111.32 * math.cos(point.latitude * math.pi / 180).abs();
    final height =
        (bounds.northeast.latitude - bounds.southwest.latitude).abs() * 111.32;
    widget.onMove(point, width, math.sqrt(width * width + height * height) / 2);
  }

  @override
  Widget build(BuildContext context) => gm.GoogleMap(
    initialCameraPosition: gm.CameraPosition(
      target: gm.LatLng(point.latitude, point.longitude),
      zoom: 11.5,
    ),
    onMapCreated: (c) => controller = c,
    onCameraMove: (camera) => point = GeoPoint(
      latitude: camera.target.latitude,
      longitude: camera.target.longitude,
    ),
    onCameraIdle: _idle,
    zoomControlsEnabled: false,
    myLocationButtonEnabled: false,
    mapToolbarEnabled: false,
    markers: {
      for (final a in widget.visible)
        gm.Marker(
          markerId: gm.MarkerId(a.id),
          position: gm.LatLng(a.latitude, a.longitude),
          zIndexInt: a.id == widget.selectedId ? 1 : 0,
          icon: gm.BitmapDescriptor.defaultMarkerWithHue(
            a.id == widget.selectedId
                ? gm.BitmapDescriptor.hueRed
                : gm.BitmapDescriptor.hueAzure,
          ),
          infoWindow: gm.InfoWindow(title: pinLabel(a)),
          onTap: () => widget.onSelect(a.id),
        ),
    },
  );
}
