import 'package:geolocator/geolocator.dart';

import '../activities/domain/activity.dart';

enum LocationAccess { granted, denied, permanentlyDenied, serviceOff }

class LocationResult {
  const LocationResult(this.access, {this.point});
  final LocationAccess access;
  final GeoPoint? point;
}

abstract interface class LocationService {
  Future<LocationResult> locate();
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationResult> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(LocationAccess.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(LocationAccess.permanentlyDenied);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult(LocationAccess.denied);
      }
      final position = await Geolocator.getCurrentPosition();
      return LocationResult(
        LocationAccess.granted,
        point: GeoPoint(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );
    } on LocationServiceDisabledException {
      return const LocationResult(LocationAccess.serviceOff);
    } catch (_) {
      return const LocationResult(LocationAccess.denied);
    }
  }
}

/// Deterministic location for previews and widget tests that construct AppShell directly.
class PreviewLocationService implements LocationService {
  const PreviewLocationService();

  @override
  Future<LocationResult> locate() async => const LocationResult(
    LocationAccess.granted,
    point: GeoPoint(latitude: 51.5074, longitude: -0.1278),
  );
}
