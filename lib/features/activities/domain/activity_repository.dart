import 'activity.dart';
import 'activity_query.dart';

abstract interface class ActivityRepository {
  Future<List<Activity>> getActivities();

  /// The activities that satisfy [query], in the repository's own order.
  Future<List<Activity>> search(ActivityQuery query);

  /// The activity with [id], or null when there is none.
  Future<Activity?> getActivity(String id);
}
