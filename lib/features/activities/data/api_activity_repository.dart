import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_snapshot.dart';
import '../domain/activity.dart';
import '../domain/activity_query.dart';
import '../domain/activity_repository.dart';

/// Worker-backed activities. Cached responses are keyed by the request URL.
class ApiActivityRepository implements PagedActivityRepository {
  ApiActivityRepository({
    required this.baseUrl,
    http.Client? client,
    SharedPreferencesAsync? storage,
    this.timeout = const Duration(seconds: 8),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _client = client ?? http.Client(),
       _storage = storage ?? SharedPreferencesAsync();

  final String baseUrl;
  final http.Client _client;
  final SharedPreferencesAsync _storage;
  final Duration timeout;
  final DateTime Function() _now;

  /// True when the last answer came from the saved copy because the request
  /// failed.
  bool offline = false;

  /// When the saved copy behind the last answer was fetched. Null after a
  /// fresh answer, and null when the copy is an old entry with no time.
  DateTime? cachedAt;
  final Map<String, GeoPoint> _origins = {};
  static const _london = GeoPoint(latitude: 51.5074, longitude: -0.1278);

  @override
  Future<List<Activity>> getActivities() => search(const ActivityQuery());

  @override
  Future<List<Activity>> search(ActivityQuery query) async =>
      (await searchPage(query)).items;

  @override
  Future<ActivityPage> searchPage(ActivityQuery query, {String? cursor}) async {
    final point = query.location ?? _london;
    final params = <String, String>{
      'lat': point.latitude.toStringAsFixed(3),
      'lng': point.longitude.toStringAsFixed(3),
      if (query.radiusKm != null)
        'radius_mi': (query.radiusKm! / 1.609344).toString(),
      if (query.maxPrice != null) 'max_price': query.maxPrice.toString(),
      if (query.from != null) 'from': query.from!.toUtc().toIso8601String(),
      if (query.until != null) 'until': query.until!.toUtc().toIso8601String(),
      if (query.moods.isNotEmpty)
        'moods': (query.moods.toList()..sort()).join(','),
      if (query.text?.isNotEmpty ?? false) 'q': query.text!,
      if (query.category != null) 'category': query.category!,
      'cursor': ?cursor,
    };
    final uri = _uri('/v1/activities', params);
    final data = await _load(uri);
    final map = data as Map<String, dynamic>;
    if (kDebugMode &&
        (map['sources'] as Map?)?.values.contains('degraded') == true) {
      debugPrint('Activity source degraded');
    }
    final items = map['items'] as List;
    final result = <Activity>[];
    for (final item in items) {
      try {
        final activity = _parse(item as Map<String, dynamic>, point);
        _origins[activity.id] = point;
        result.add(activity);
      } on Object {
        /* Ignore malformed items. */
      }
    }
    final next = map['cursor'];
    return ActivityPage(
      result,
      next is String && next.isNotEmpty ? next : null,
    );
  }

  /// Returns the nearest known area for the feed header, when the backend has it.
  Future<String?> reversePlace(GeoPoint point) async {
    try {
      final data = await _load(
        _uri('/v1/places/reverse', {
          'lat': point.latitude.toStringAsFixed(3),
          'lng': point.longitude.toStringAsFixed(3),
        }),
      );
      final place = data as Map<String, dynamic>;
      final neighbourhood = place['neighbourhood'] as String?;
      final city = place['city'] as String?;
      return neighbourhood?.isNotEmpty == true ? neighbourhood : city;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Activity?> getActivity(String id) async {
    final uri = _uri('/v1/activities/${Uri.encodeComponent(id)}', {});
    try {
      final data = await _load(uri);
      return _parse(data as Map<String, dynamic>, _origins[id] ?? _london);
    } on _NotFound {
      // Only a provider that can look an event up by id can confirm a
      // removal. An old Worker answers 404 for every Skiddle event, and a 404
      // for an id from an unknown provider is just as unclear. Neither says
      // anything about the event, so neither reads as a removal.
      if (!_lookupPrefixes.any(id.startsWith)) {
        throw const ActivityLookupUnsupported();
      }
      return null;
    }
  }

  /// Providers that can look one event up by id. A 404 from any other id
  /// (Skiddle, or a prefix this app does not know) means "cannot check".
  static const _lookupPrefixes = ['tm:', 'viator:', 'place:geoapify:'];

  Uri _uri(String path, Map<String, String> query) {
    final base = Uri.parse(baseUrl);
    if (!base.hasScheme || base.host.isEmpty) {
      throw StateError('API_BASE_URL must be an absolute URL');
    }
    return base
        .resolve(path)
        .replace(queryParameters: query.isEmpty ? null : query);
  }

  Future<dynamic> _load(Uri uri) async {
    final key = 'activity.api.${uri.toString()}';
    Object? failure;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _client
            .get(uri, headers: {'X-App-Build': appBuild})
            .timeout(timeout);
        if (response.statusCode == 404) throw _NotFound();
        if (response.statusCode == 501) throw const ActivityLookupUnsupported();
        if (response.statusCode >= 500) throw _Retryable();
        if (response.statusCode != 200) {
          throw StateError('Activity request failed');
        }
        final decoded = jsonDecode(response.body);
        // Validate the envelope before replacing a good cache entry.
        if (decoded is! Map<String, dynamic> ||
            (uri.path.endsWith('/activities') && decoded['items'] is! List)) {
          throw const FormatException('Invalid activity response');
        }
        await _storage.setString(
          key,
          jsonEncode({
            _wrapperMarker: 1,
            'fetchedAt': _now().toUtc().toIso8601String(),
            'body': response.body,
          }),
        );
        offline = false;
        cachedAt = null;
        return decoded;
      } on _NotFound {
        rethrow;
      } on ActivityLookupUnsupported {
        rethrow;
      } on Object catch (e) {
        failure = e;
        if (e is! TimeoutException &&
            e is! http.ClientException &&
            e is! _Retryable) {
          break;
        }
      }
    }
    final cached = await _storage.getString(key);
    if (cached != null) {
      final entry = _readEntry(cached);
      offline = true;
      cachedAt = entry.fetchedAt;
      return entry.body;
    }
    throw failure ?? StateError('Activity request failed');
  }

  /// Reads a saved entry in either format: the wrapper with a fetch time, or
  /// the bare body written by earlier versions (time unknown).
  static ({dynamic body, DateTime? fetchedAt}) _readEntry(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic> &&
        decoded[_wrapperMarker] == 1 &&
        decoded['body'] is String) {
      final at = decoded['fetchedAt'];
      return (
        body: jsonDecode(decoded['body'] as String),
        fetchedAt: at is String ? DateTime.tryParse(at) : null,
      );
    }
    return (body: decoded, fetchedAt: null);
  }

  static const _wrapperMarker = 'sidequestCache';

  Activity _parse(Map<String, dynamic> j, GeoPoint origin) {
    final id = j['id'] as String;
    final title = j['title'] as String;
    if (id.isEmpty || title.isEmpty) throw const FormatException();
    final kind = ActivityKind.values.byName(j['kind'] as String);
    final coordinates = j['coordinates'] as Map<String, dynamic>?;
    final lat = (coordinates?['lat'] as num?)?.toDouble() ?? origin.latitude;
    final lng = (coordinates?['lng'] as num?)?.toDouble() ?? origin.longitude;
    final p = j['price'] as Map<String, dynamic>;
    final currency = p['currency'] as String? ?? 'GBP';
    final price = switch (p['kind']) {
      'free' => ActivityPrice.free(currency: currency),
      'range' => ActivityPrice(
        from: (p['from'] as num).toDouble(),
        to: (p['to'] as num?)?.toDouble(),
        currency: currency,
      ),
      'unknown' => const ActivityPrice.unknown(),
      _ => throw const FormatException(),
    };
    DateTime? date(Object? value) =>
        value == null ? null : DateTime.parse(value as String);
    final slots = (j['timeSlots'] as List? ?? []).map((s) {
      final start = date((s as Map<String, dynamic>)['startsAt'])!;
      return TimeSlot(
        timeLabel:
            '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}',
        startsAt: start,
      );
    }).toList();
    return Activity(
      id: id,
      title: title,
      category: j['category'] as String? ?? kind.name,
      neighbourhood: j['address'] as String? ?? '',
      latitude: lat,
      longitude: lng,
      distanceKm: _distance(origin, lat, lng),
      rating: (j['rating'] as num?)?.toDouble(),
      hostName: j['hostName'] as String? ?? j['source'] as String,
      hostUrl: j['bookingUrl'] as String? ?? '',
      description: j['description'] as String? ?? '',
      kind: kind,
      source: j['source'] as String,
      startsAt: date(j['startsAt']),
      endsAt: date(j['endsAt']),
      venue: j['venue'] as String?,
      price: price,
      imageUrl: j['imageUrl'] as String?,
      imageCredit: j['imageCredit'] as String?,
      thumbnailUrl: j['thumbnailUrl'] as String?,
      featuredImage: parseFeaturedImage(j['featuredImage']),
      bookingUrl: j['bookingUrl'] as String?,
      duration: j['durationMinutes'] == null
          ? null
          : Duration(minutes: j['durationMinutes'] as int),
      groupSize: j['groupSize'] as int?,
      skillLevel: j['skillLevel'] as String?,
      inclusions: (j['inclusions'] as List?)?.cast<String>(),
      timeSlots: slots,
    );
  }

  double _distance(GeoPoint p, double lat, double lng) {
    const rad = math.pi / 180;
    final dLat = (lat - p.latitude) * rad;
    final dLng = (lng - p.longitude) * rad;
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(p.latitude * rad) *
            math.cos(lat * rad) *
            math.pow(math.sin(dLng / 2), 2);
    return 12742 * math.asin(math.sqrt(a.clamp(0, 1)));
  }
}

const appBuild = String.fromEnvironment(
  'FLUTTER_BUILD_NUMBER',
  defaultValue: '1',
);

class _NotFound implements Exception {}

class _Retryable implements Exception {}
