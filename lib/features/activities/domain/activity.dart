import 'dart:math' as math;

import '../../../core/market/market.dart';

/// What kind of listing an [Activity] is.
enum ActivityKind { experience, event, place }

/// A point on the map, in degrees.
class GeoPoint {
  const GeoPoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

enum _PriceKind { range, free, unknown }

/// What an activity costs: an amount or range, free, or not known.
class ActivityPrice {
  /// A price of [from], up to [to] when the provider gives a range.
  const ActivityPrice({
    required double this.from,
    this.to,
    this.currency = launchCurrency,
  }) : _kind = _PriceKind.range;

  const ActivityPrice.free({this.currency = launchCurrency})
    : _kind = _PriceKind.free,
      from = null,
      to = null;

  const ActivityPrice.unknown()
    : _kind = _PriceKind.unknown,
      from = null,
      to = null,
      currency = launchCurrency;

  final _PriceKind _kind;

  /// Lowest price, or null when free or unknown.
  final double? from;

  /// Highest price when the provider gives a range.
  final double? to;

  /// ISO 4217 code, for example "GBP" (the launch market) or "USD".
  final String currency;

  bool get isFree => _kind == _PriceKind.free;
  bool get isUnknown => _kind == _PriceKind.unknown;

  /// Whether the activity fits a budget of [maxPrice] in [budgetCurrency].
  /// An unknown price is never ruled out, as nothing says it costs too much.
  /// A price in another currency is not ruled out either: no exchange rate
  /// is known, so the two amounts cannot be compared.
  bool withinBudget(double maxPrice, String budgetCurrency) => switch (_kind) {
    _PriceKind.range => currency != budgetCurrency || from! <= maxPrice,
    _PriceKind.free || _PriceKind.unknown => true,
  };
}

/// A bookable time on an activity, with the places left when known.
class TimeSlot {
  const TimeSlot({required this.timeLabel, this.spotsLeft, this.startsAt});

  final String timeLabel;
  final int? spotsLeft;

  /// The date and time of the slot, when the provider gives one.
  final DateTime? startsAt;
}

/// One opening interval of a place on a weekday. Minutes count from midnight
/// of that weekday; [closesAtMinutes] above 1440 means it closes after midnight.
class OpeningPeriod {
  const OpeningPeriod({
    required this.weekday,
    required this.opensAtMinutes,
    required this.closesAtMinutes,
  });

  /// 1 for Monday to 7 for Sunday, as [DateTime.weekday].
  final int weekday;
  final int opensAtMinutes;
  final int closesAtMinutes;
}

/// Whether a place is open at a moment, and when it closes if it is.
class OpenStatus {
  const OpenStatus.open({required int this.closesAtMinutes}) : isOpen = true;
  const OpenStatus.closed() : isOpen = false, closesAtMinutes = null;

  final bool isOpen;

  /// Minutes from midnight (0-1439) at which an open place closes.
  final int? closesAtMinutes;
}

/// The weekly opening hours of a place.
class OpeningHours {
  const OpeningHours(this.periods);

  final List<OpeningPeriod> periods;

  /// The status at [now], in the device time zone.
  OpenStatus statusAt(DateTime now) {
    final minute = now.hour * 60 + now.minute;
    final yesterday = now.weekday == 1 ? 7 : now.weekday - 1;
    for (final p in periods) {
      if (p.weekday == now.weekday &&
          minute >= p.opensAtMinutes &&
          minute < p.closesAtMinutes) {
        return OpenStatus.open(closesAtMinutes: p.closesAtMinutes % 1440);
      }
      if (p.weekday == yesterday &&
          p.closesAtMinutes > 1440 &&
          minute < p.closesAtMinutes - 1440) {
        return OpenStatus.open(closesAtMinutes: p.closesAtMinutes - 1440);
      }
    }
    return const OpenStatus.closed();
  }
}

/// A photo whose pixel size the provider states.
class FeaturedImage {
  const FeaturedImage({
    required this.url,
    required this.width,
    required this.height,
  });

  final String url;
  final int width;
  final int height;
}

/// An activity listed in Sidequest, from any provider. Facts a provider does
/// not supply are null, and the screens hide them.
class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.category,
    required this.neighbourhood,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.rating,
    required this.hostName,
    required this.hostUrl,
    required this.description,
    this.kind = ActivityKind.experience,
    this.source,
    this.startsAt,
    this.endsAt,
    this.venue,
    this.openingHours,
    this.price = const ActivityPrice.unknown(),
    this.duration,
    this.groupSize,
    this.statusLine,
    this.imageAsset,
    this.imageUrl,
    this.imageCredit,
    this.thumbnailUrl,
    this.featuredImage,
    this.bookingUrl,
    this.timeSlots = const [],
    this.inclusions,
    this.skillLevel,
    this.hostVerified,
  });

  final String id;
  final String title;
  final String category;
  final String neighbourhood;
  final ActivityKind kind;

  /// The provider, for attribution, for example "viator". Null for none.
  final String? source;

  /// Start and end of an event, or null.
  final DateTime? startsAt;
  final DateTime? endsAt;

  /// Where an event happens, for example "Fort Mason Center". Null when not
  /// known.
  final String? venue;

  /// Weekly hours of a place. Null when the provider gives none.
  final OpeningHours? openingHours;

  /// Approximate centre of the neighbourhood, or the venue when a provider
  /// gives one.
  final double latitude;
  final double longitude;

  /// Distance from the search point, in kilometres.
  final double distanceKm;
  final ActivityPrice price;
  final Duration? duration;
  final int? groupSize;
  final double? rating;
  final String? statusLine;

  /// Bundled asset path under `assets/images/`, used when there is no
  /// [imageUrl]. A failed remote image uses a placeholder instead.
  final String? imageAsset;
  final String? imageUrl;

  /// Who to credit for [imageUrl].
  final String? imageCredit;

  /// A small photo for list rows, when the provider offers one.
  final String? thumbnailUrl;

  /// A photo with stated pixel size, for the one large photo on Discover.
  final FeaturedImage? featuredImage;
  final String hostName;
  final String hostUrl;

  /// Where to book. The screens open [hostUrl] when this is null.
  final String? bookingUrl;
  final List<TimeSlot> timeSlots;
  final String description;
  final List<String>? inclusions;

  /// For example "All levels".
  final String? skillLevel;
  final bool? hostVerified;

  /// Returns this listing with its straight-line distance from [point].
  Activity fromPoint(GeoPoint point) {
    final lat1 = point.latitude * math.pi / 180;
    final lat2 = latitude * math.pi / 180;
    final dLat = lat2 - lat1;
    final dLng = (longitude - point.longitude) * math.pi / 180;
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLng / 2), 2);
    final km = 6371 * 2 * math.asin(math.sqrt(h.clamp(0.0, 1.0)));
    return Activity(
      id: id,
      title: title,
      category: category,
      neighbourhood: neighbourhood,
      kind: kind,
      source: source,
      startsAt: startsAt,
      endsAt: endsAt,
      venue: venue,
      openingHours: openingHours,
      latitude: latitude,
      longitude: longitude,
      distanceKm: km,
      price: price,
      duration: duration,
      groupSize: groupSize,
      rating: rating,
      statusLine: statusLine,
      imageAsset: imageAsset,
      imageUrl: imageUrl,
      imageCredit: imageCredit,
      thumbnailUrl: thumbnailUrl,
      featuredImage: featuredImage,
      bookingUrl: bookingUrl,
      hostName: hostName,
      hostUrl: hostUrl,
      timeSlots: timeSlots,
      description: description,
      inclusions: inclusions,
      skillLevel: skillLevel,
      hostVerified: hostVerified,
    );
  }
}
