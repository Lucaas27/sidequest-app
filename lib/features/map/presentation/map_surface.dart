import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/market/market_format.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';

/// OpenFreeMap's free vector style. No account or key is needed.
const String mapStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// Where the OpenStreetMap credit links to.
final Uri openStreetMapCopyright = Uri.parse(
  'https://www.openstreetmap.org/copyright',
);

/// Height of the credit strip along the bottom of the real map. The map
/// screen keeps its overlays above it so the credit stays visible.
const double mapCreditHeight = 16;

/// When true, [defaultMapSurface] draws [FallbackMapSurface]. Widget tests
/// set it (see `test/flutter_test_config.dart`) so no platform view or
/// network map is created.
@visibleForTesting
bool useFallbackMapSurface = false;

/// Price label on a pin: "Free" or "£42", or null when the price is unknown.
/// Same format as the price line, so a pin and its card agree.
String? pinLabel(Activity a) {
  final from = a.price.from;
  if (a.price.isFree) return 'Free';
  if (from == null) return null;
  return formatMoney(from, currency: a.price.currency);
}

/// Builds the map behind the pins. The app uses [MapLibreMapSurface]; tests
/// use [FallbackMapSurface].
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
) => useFallbackMapSurface
    ? FallbackMapSurface(
        visible: visible,
        selectedId: selectedId,
        onSelect: onSelect,
        centre: centre,
        onMove: onMove,
      )
    : MapLibreMapSurface(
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

/// The credit line OpenFreeMap and OpenStreetMap ask for. "OpenStreetMap"
/// opens the OpenStreetMap copyright page.
class MapCreditLine extends StatelessWidget {
  const MapCreditLine({this.onOpenLink, super.key});

  /// Opens a link. Defaults to the browser; tests pass a fake.
  final Future<void> Function(Uri uri)? onOpenLink;

  static const String text =
      'OpenFreeMap © OpenMapTiles Data from OpenStreetMap';

  Future<void> _open(Uri uri) async {
    final open = onOpenLink;
    if (open != null) return open(uri);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(fontSize: 10, height: 1.2, color: scheme.onSurfaceVariant);
    return Semantics(
      container: true,
      label: text,
      link: true,
      onTap: () => _open(openStreetMapCopyright),
      child: ExcludeSemantics(
        // Scales down rather than cutting the credit off on narrow screens
        // or with large text.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: GestureDetector(
            key: const Key('mapCredit'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _open(openStreetMapCopyright),
            child: Text.rich(
              const TextSpan(
                text: 'OpenFreeMap © OpenMapTiles Data from ',
                children: [
                  TextSpan(
                    text: 'OpenStreetMap',
                    style: TextStyle(decoration: TextDecoration.underline),
                  ),
                ],
              ),
              style: style,
              maxLines: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// Real street map from OpenFreeMap, drawn with MapLibre. The price pins are
/// the app's own widgets, placed over the map at each activity's screen
/// position.
class MapLibreMapSurface extends StatefulWidget {
  const MapLibreMapSurface({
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

  static const double initialZoom = 11.5;

  @override
  State<MapLibreMapSurface> createState() => _MapLibreMapSurfaceState();
}

class _MapLibreMapSurfaceState extends State<MapLibreMapSurface> {
  ml.MapLibreMapController? _controller;
  late GeoPoint _point = widget.centre.value;
  Map<String, Offset> _pins = const {};
  bool _placing = false;
  bool _placeAgain = false;

  @override
  void initState() {
    super.initState();
    widget.centre.addListener(_recenter);
  }

  @override
  void didUpdateWidget(MapLibreMapSurface old) {
    super.didUpdateWidget(old);
    if (old.centre != widget.centre) {
      old.centre.removeListener(_recenter);
      widget.centre.addListener(_recenter);
    }
    if (!listEquals(old.visible, widget.visible)) _placePins();
  }

  @override
  void dispose() {
    widget.centre.removeListener(_recenter);
    super.dispose();
  }

  void _recenter() {
    final p = widget.centre.value;
    _controller?.animateCamera(
      ml.CameraUpdate.newLatLng(ml.LatLng(p.latitude, p.longitude)),
    );
  }

  /// Converts every visible activity to a screen position in one call. A
  /// call that arrives while one is running is folded into one more run.
  Future<void> _placePins() async {
    final c = _controller;
    if (c == null) return;
    if (_placing) {
      _placeAgain = true;
      return;
    }
    _placing = true;
    try {
      do {
        _placeAgain = false;
        final activities = widget.visible;
        final points = await c.toScreenLocationBatch([
          for (final a in activities) ml.LatLng(a.latitude, a.longitude),
        ]);
        if (!mounted) return;
        setState(() {
          _pins = {
            for (var i = 0; i < activities.length && i < points.length; i++)
              activities[i].id: Offset(
                points[i].x.toDouble(),
                points[i].y.toDouble(),
              ),
          };
        });
      } while (_placeAgain && mounted);
    } catch (_) {
      // The map can be torn down mid-call; the next camera event retries.
    } finally {
      _placing = false;
    }
  }

  Future<void> _idle() async {
    final c = _controller;
    if (c == null) return;
    _placePins();
    final ml.LatLngBounds bounds;
    try {
      bounds = await c.getVisibleRegion();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final target = c.cameraPosition?.target;
    if (target != null) {
      _point = GeoPoint(latitude: target.latitude, longitude: target.longitude);
    }
    var longitudeSpan =
        (bounds.northeast.longitude - bounds.southwest.longitude).abs();
    if (longitudeSpan > 180) longitudeSpan = 360 - longitudeSpan;
    final width =
        longitudeSpan *
        111.32 *
        math.cos(_point.latitude * math.pi / 180).abs();
    final height =
        (bounds.northeast.latitude - bounds.southwest.latitude).abs() * 111.32;
    widget.onMove(
      _point,
      width,
      math.sqrt(width * width + height * height) / 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final ordered = [
      ...widget.visible.where((a) => a.id != widget.selectedId),
      ...widget.visible.where((a) => a.id == widget.selectedId),
    ];
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: Semantics(
            label: 'Map',
            child: ml.MapLibreMap(
              styleString: mapStyleUrl,
              initialCameraPosition: ml.CameraPosition(
                target: ml.LatLng(_point.latitude, _point.longitude),
                zoom: MapLibreMapSurface.initialZoom,
              ),
              onMapCreated: (c) => _controller = c,
              onStyleLoadedCallback: _placePins,
              trackCameraPosition: true,
              onCameraMove: (camera) {
                _point = GeoPoint(
                  latitude: camera.target.latitude,
                  longitude: camera.target.longitude,
                );
                _placePins();
              },
              onCameraIdle: _idle,
              compassEnabled: false,
              myLocationEnabled: false,
              rotateGesturesEnabled: false,
              tiltGesturesEnabled: false,
              // The app draws its own credit line below.
              attributionEnabled: false,
              logoEnabled: false,
            ),
          ),
        ),
        for (final a in ordered)
          if (_pins[a.id] case final at?)
            Positioned(
              left: at.dx,
              top: at.dy,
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
        Positioned(
          left: 0,
          right: 0,
          bottom: safeBottom,
          height: mapCreditHeight,
          child: ColoredBox(
            color: scheme.surface.withValues(alpha: 0.75),
            child: const Center(child: MapCreditLine()),
          ),
        ),
      ],
    );
  }
}
