import '../../features/activities/domain/activity.dart';

/// Cities offered when device location is unavailable or switched off.
const launchCities = <String, GeoPoint>{
  'London': GeoPoint(latitude: 51.5074, longitude: -0.1278),
  'Birmingham': GeoPoint(latitude: 52.4862, longitude: -1.8904),
  'Manchester': GeoPoint(latitude: 53.4808, longitude: -2.2426),
  'Edinburgh': GeoPoint(latitude: 55.9533, longitude: -3.1883),
  'Glasgow': GeoPoint(latitude: 55.8642, longitude: -4.2518),
};
