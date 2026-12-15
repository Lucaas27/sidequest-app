import '../domain/activity.dart';

/// Turns an [Activity] into JSON-safe data and back, so a saved spot can be
/// drawn offline. Everything the cards and the detail screen show is kept.
Map<String, Object?> activityToJson(Activity a) => {
  'id': a.id,
  'title': a.title,
  'category': a.category,
  'neighbourhood': a.neighbourhood,
  'kind': a.kind.name,
  'source': a.source,
  'startsAt': a.startsAt?.toIso8601String(),
  'endsAt': a.endsAt?.toIso8601String(),
  'venue': a.venue,
  'openingHours': a.openingHours == null
      ? null
      : [
          for (final p in a.openingHours!.periods)
            {
              'weekday': p.weekday,
              'opens': p.opensAtMinutes,
              'closes': p.closesAtMinutes,
            },
        ],
  'latitude': a.latitude,
  'longitude': a.longitude,
  'distanceKm': a.distanceKm,
  'price': _priceToJson(a.price),
  'durationMinutes': a.duration?.inMinutes,
  'groupSize': a.groupSize,
  'rating': a.rating,
  'statusLine': a.statusLine,
  'imageAsset': a.imageAsset,
  'imageUrl': a.imageUrl,
  'imageCredit': a.imageCredit,
  'thumbnailUrl': a.thumbnailUrl,
  'featuredImage': switch (a.featuredImage) {
    final f? => {'url': f.url, 'width': f.width, 'height': f.height},
    _ => null,
  },
  'hostName': a.hostName,
  'hostUrl': a.hostUrl,
  'bookingUrl': a.bookingUrl,
  'timeSlots': [
    for (final s in a.timeSlots)
      {
        'timeLabel': s.timeLabel,
        'spotsLeft': s.spotsLeft,
        'startsAt': s.startsAt?.toIso8601String(),
      },
  ],
  'description': a.description,
  'inclusions': a.inclusions,
  'skillLevel': a.skillLevel,
  'hostVerified': a.hostVerified,
};

/// Reads a snapshot. Throws when a required field is missing or has the wrong
/// type; callers drop that entry.
Activity activityFromJson(Map<String, Object?> j) => Activity(
  id: j['id']! as String,
  title: j['title']! as String,
  category: j['category']! as String,
  neighbourhood: j['neighbourhood']! as String,
  kind: ActivityKind.values.byName(j['kind']! as String),
  source: j['source'] as String?,
  startsAt: _date(j['startsAt']),
  endsAt: _date(j['endsAt']),
  venue: j['venue'] as String?,
  openingHours: switch (j['openingHours']) {
    final List l => OpeningHours([
      for (final p in l.cast<Map<String, Object?>>())
        OpeningPeriod(
          weekday: p['weekday']! as int,
          opensAtMinutes: p['opens']! as int,
          closesAtMinutes: p['closes']! as int,
        ),
    ]),
    _ => null,
  },
  latitude: (j['latitude']! as num).toDouble(),
  longitude: (j['longitude']! as num).toDouble(),
  distanceKm: (j['distanceKm']! as num).toDouble(),
  price: _priceFromJson(j['price']! as Map<String, Object?>),
  duration: switch (j['durationMinutes']) {
    final int m => Duration(minutes: m),
    _ => null,
  },
  groupSize: j['groupSize'] as int?,
  rating: (j['rating'] as num?)?.toDouble(),
  statusLine: j['statusLine'] as String?,
  imageAsset: j['imageAsset'] as String?,
  imageUrl: j['imageUrl'] as String?,
  imageCredit: j['imageCredit'] as String?,
  thumbnailUrl: j['thumbnailUrl'] as String?,
  featuredImage: parseFeaturedImage(j['featuredImage']),
  hostName: j['hostName']! as String,
  hostUrl: j['hostUrl']! as String,
  bookingUrl: j['bookingUrl'] as String?,
  timeSlots: [
    for (final s in (j['timeSlots']! as List).cast<Map<String, Object?>>())
      TimeSlot(
        timeLabel: s['timeLabel']! as String,
        spotsLeft: s['spotsLeft'] as int?,
        startsAt: _date(s['startsAt']),
      ),
  ],
  description: j['description']! as String,
  inclusions: (j['inclusions'] as List?)?.cast<String>(),
  skillLevel: j['skillLevel'] as String?,
  hostVerified: j['hostVerified'] as bool?,
);

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

Map<String, Object?> _priceToJson(ActivityPrice p) => {
  'type': p.isFree
      ? 'free'
      : p.isUnknown
      ? 'unknown'
      : 'range',
  'from': p.from,
  'to': p.to,
  'currency': p.currency,
};

ActivityPrice _priceFromJson(Map<String, Object?> j) {
  final currency = j['currency']! as String;
  return switch (j['type']) {
    'free' => ActivityPrice.free(currency: currency),
    'unknown' => const ActivityPrice.unknown(),
    'range' => ActivityPrice(
      from: (j['from']! as num).toDouble(),
      to: (j['to'] as num?)?.toDouble(),
      currency: currency,
    ),
    _ => throw const FormatException('Unknown price type'),
  };
}

/// The photo with a stated size from JSON, or null when it is missing or not a
/// valid size.
FeaturedImage? parseFeaturedImage(Object? value) {
  if (value is! Map) return null;
  final url = value['url'];
  final width = value['width'];
  final height = value['height'];
  if (url is! String || width is! num || height is! num) return null;
  if (width <= 0 || height <= 0) return null;
  return FeaturedImage(url: url, width: width.toInt(), height: height.toInt());
}
