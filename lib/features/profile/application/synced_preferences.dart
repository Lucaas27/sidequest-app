/// The preferences as the account stores them (the Worker's `Preferences`).
class SyncedPreferences {
  const SyncedPreferences({
    required this.locationServices,
    required this.moods,
    required this.maxPrice,
    required this.maxDistance,
    required this.currency,
    required this.distanceUnit,
  });

  final bool locationServices;
  final List<String> moods;
  final double? maxPrice;
  final double? maxDistance;
  final String currency;
  final String distanceUnit;

  Map<String, Object?> toJson() => {
    'locationServices': locationServices,
    'moods': moods,
    'maxPrice': maxPrice,
    'maxDistance': maxDistance,
    'currency': currency,
    'distanceUnit': distanceUnit,
  };

  /// Throws when the shape is wrong; the client turns that into a failure.
  factory SyncedPreferences.fromJson(Map<String, Object?> j) =>
      SyncedPreferences(
        locationServices: j['locationServices']! as bool,
        moods: (j['moods']! as List).cast<String>(),
        maxPrice: (j['maxPrice'] as num?)?.toDouble(),
        maxDistance: (j['maxDistance'] as num?)?.toDouble(),
        currency: j['currency']! as String,
        distanceUnit: j['distanceUnit']! as String,
      );
}

/// The account's preferences and when they last changed.
class StoredPreferences {
  const StoredPreferences(this.preferences, this.changedAt);

  final SyncedPreferences preferences;
  final DateTime changedAt;
}
