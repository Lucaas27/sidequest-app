/// A bookable time on an activity, with the places left.
class TimeSlot {
  const TimeSlot({required this.timeLabel, required this.spotsLeft});

  final String timeLabel;
  final int spotsLeft;
}

/// An activity listed in Sidequest. Links open the host's own site.
class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.category,
    required this.neighbourhood,
    required this.latitude,
    required this.longitude,
    required this.distanceMiles,
    required this.duration,
    required this.groupSize,
    required this.priceDollars,
    required this.rating,
    required this.statusLine,
    required this.imageAsset,
    required this.hostName,
    required this.hostUrl,
    required this.timeSlots,
    required this.description,
    required this.inclusions,
    required this.skillLevel,
    required this.hostVerified,
  });

  final String id;
  final String title;
  final String category;
  final String neighbourhood;

  /// Approximate, neighbourhood level. Never a venue or an address.
  final double latitude;

  /// Approximate, neighbourhood level. Never a venue or an address.
  final double longitude;
  final double distanceMiles;
  final Duration duration;
  final int groupSize;
  final double priceDollars;
  final double rating;
  final String statusLine;

  /// Asset path under `assets/images/`.
  final String imageAsset;
  final String hostName;
  final String hostUrl;
  final List<TimeSlot> timeSlots;
  final String description;
  final List<String> inclusions;

  /// For example "All levels".
  final String skillLevel;
  final bool hostVerified;
}
