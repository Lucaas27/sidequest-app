import 'activity.dart';

/// Activity categories each mood stands for. "Cozy night" and "Solo friendly"
/// are not listed: no [Activity] field matches them, so they never change a
/// result.
const Map<String, Set<String>> activityMoodCategories = {
  'Creative': {'Craft', 'Music'},
  'Outdoors': {'Outdoors'},
  'Food & coffee': {'Food and drink'},
};

/// What to search for. Every field is optional; null or empty means no limit.
/// Dimensions are AND-ed; values inside [moods] and [neighbourhoods] are OR-ed.
class ActivityQuery {
  const ActivityQuery({
    this.location,
    this.radiusMiles,
    this.from,
    this.until,
    this.maxPrice,
    this.moods = const {},
    this.text,
    this.neighbourhoods = const {},
  });

  final GeoPoint? location;
  final double? radiusMiles;

  /// Date window. Activities with no date are never ruled out by it.
  final DateTime? from;
  final DateTime? until;
  final double? maxPrice;
  final Set<String> moods;
  final String? text;
  final Set<String> neighbourhoods;

  /// Whether [a] satisfies the query. Distance uses [Activity.distanceMiles],
  /// so [location] only matters to repositories that measure it themselves.
  bool matches(Activity a) {
    final categories = {for (final m in moods) ...?activityMoodCategories[m]};
    final radius = radiusMiles;
    final budget = maxPrice;
    return (radius == null || a.distanceMiles <= radius) &&
        (budget == null || a.price.withinBudget(budget)) &&
        (categories.isEmpty || categories.contains(a.category)) &&
        (neighbourhoods.isEmpty || neighbourhoods.contains(a.neighbourhood)) &&
        _inWindow(a) &&
        _matchesText(a);
  }

  bool _inWindow(Activity a) {
    if (from == null && until == null) return true;
    bool inside(DateTime start, DateTime? end) =>
        (from == null || !(end ?? start).isBefore(from!)) &&
        (until == null || !start.isAfter(until!));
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
