import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'activity_map_surface.dart';

/// Real Google map. Only built when a Maps key is configured (see
/// `MapsConfig`). Device location stays off, so no permission is requested.
class GoogleMapSurface extends ActivityMapSurface {
  const GoogleMapSurface({
    required super.activities,
    required super.selectedId,
    required super.onSelect,
    required super.padding,
    super.key,
  });

  LatLngBounds? _bounds() {
    if (activities.isEmpty) return null;
    final lats = [for (final a in activities) a.latitude];
    final lons = [for (final a in activities) a.longitude];
    return LatLngBounds(
      southwest: LatLng(lats.reduce(math.min), lons.reduce(math.min)),
      northeast: LatLng(lats.reduce(math.max), lons.reduce(math.max)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _bounds();
    return GoogleMap(
      // Keyed by the shown set, so the camera refits when the pins change.
      key: ValueKey(activities.map((a) => a.id).join(',')),
      initialCameraPosition: const CameraPosition(
        target: LatLng(37.7749, -122.4194),
        zoom: 11,
      ),
      onMapCreated: (controller) {
        if (bounds != null) {
          controller.moveCamera(CameraUpdate.newLatLngBounds(bounds, 48));
        }
      },
      padding: padding,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      markers: {
        for (final a in activities)
          Marker(
            markerId: MarkerId(a.id),
            position: LatLng(a.latitude, a.longitude),
            infoWindow: InfoWindow(title: pinPriceLabel(a)),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              a.id == selectedId
                  ? BitmapDescriptor.hueAzure
                  : BitmapDescriptor.hueRed,
            ),
            zIndexInt: a.id == selectedId ? 1 : 0,
            onTap: () => onSelect(a.id),
          ),
      },
    );
  }
}
