import '../../../core/market/market.dart';
import 'activity.dart';

/// Approximate sample-data categories for each mood.
const Map<String, Set<String>> activityMoodCategories = {
  'Creative': {'Craft', 'Music'},
  'Outdoors': {'Outdoors'},
  'Food & coffee': {'Food and drink'},
  'Cozy night': {'Food and drink', 'Music'},
  'Solo friendly': {'Food and drink', 'Craft', 'Outdoors'},
};

/// What to search for. Every field is optional; null or empty means no limit.
/// Dimensions are AND-ed; values inside [moods] and [neighbourhoods] are OR-ed.
class ActivityQuery {
  const ActivityQuery({
    this.location,
    this.radiusKm,
    this.from,
    this.until,
    this.maxPrice,
    this.currency = launchCurrency,
    this.moods = const {},
    this.text,
    this.neighbourhoods = const {},
    this.category,
  });

  final GeoPoint? location;

  /// Largest distance, in kilometres.
  final double? radiusKm;

  /// Date window. Activities with no date are never ruled out by it.
  final DateTime? from;
  final DateTime? until;

  /// Largest price, in [currency].
  final double? maxPrice;
  final String currency;
  final Set<String> moods;
  final String? text;
  final Set<String> neighbourhoods;
  final String? category;

  /// Whether [a] satisfies the query. Distance uses [Activity.distanceKm],
  /// so [location] only matters to repositories that measure it themselves.
  bool matches(Activity a) {
    final categories = {for (final m in moods) ...?activityMoodCategories[m]};
    final radius = radiusKm;
    final budget = maxPrice;
    return (radius == null || a.distanceKm <= radius) &&
        (budget == null || a.price.withinBudget(budget, currency)) &&
        (categories.isEmpty || categories.contains(a.category)) &&
        (neighbourhoods.isEmpty || neighbourhoods.contains(a.neighbourhood)) &&
        _inWindow(a) &&
        _matchesText(a);
  }

  bool _inWindow(Activity a) {
    if (from == null && until == null) return true;
    bool inside(DateTime start, DateTime? end) =>
        (from == null || !(end ?? start).isBefore(from!)) &&
        (until == null || start.isBefore(until!));
    final start = a.startsAt;
    if (start != null) return inside(start, a.endsAt);
    final dated = [
      for (final s in a.timeSlots)
        if (s.startsAt != null) s.startsAt!,
    ];
    if (dated.isEmpty) return true;
    return dated.any((d) => inside(d, null));
  }

  bool _matchesText(Activity a) {
    final needle = text?.trim().toLowerCase() ?? '';
    if (needle.isEmpty) return true;
    return [
      a.title,
      a.category,
      a.description,
      a.neighbourhood,
      a.hostName,
    ].any((field) => field.toLowerCase().contains(needle));
  }
}
