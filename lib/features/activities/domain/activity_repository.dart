import 'activity.dart';

abstract interface class ActivityRepository {
  Future<List<Activity>> getActivities();

  /// The activity with [id], or null when there is none.
  Future<Activity?> getActivity(String id);
}
