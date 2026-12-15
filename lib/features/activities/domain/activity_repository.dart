import 'activity.dart';
import 'activity_query.dart';

abstract interface class ActivityRepository {
  Future<List<Activity>> getActivities();

  /// The activities that satisfy [query], in the repository's own order.
  Future<List<Activity>> search(ActivityQuery query);

  /// The activity with [id]. Null means the provider confirmed it is gone.
  /// A lookup that fails throws, and one that cannot be answered at all throws
  /// [ActivityLookupUnsupported]. Neither says the activity was removed.
  Future<Activity?> getActivity(String id);
}

/// The provider has no way to look this activity up again, so the details the
/// app already holds are all there is. This is not a removal.
class ActivityLookupUnsupported implements Exception {
  const ActivityLookupUnsupported();
}

/// One page of results and the cursor for the next, null at the end.
class ActivityPage {
  const ActivityPage(this.items, this.cursor);

  final List<Activity> items;
  final String? cursor;
}

/// A repository that serves results a page at a time.
abstract interface class PagedActivityRepository implements ActivityRepository {
  Future<ActivityPage> searchPage(ActivityQuery query, {String? cursor});
}
