import 'activity.dart';
import 'activity_query.dart';

abstract interface class ActivityRepository {
  Future<List<Activity>> getActivities();

  /// The activities that satisfy [query], in the repository's own order.
  Future<List<Activity>> search(ActivityQuery query);

  /// The activity with [id], or null when there is none.
  Future<Activity?> getActivity(String id);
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
