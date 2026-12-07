import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';

/// The sample experiences only, without the sample event and place. Tests of
/// filters and counts use it so they don't depend on the other kinds.
class ExperienceSampleRepository implements ActivityRepository {
  const ExperienceSampleRepository();

  static const _all = SampleActivityRepository();

  @override
  Future<List<Activity>> getActivities() async => [
    for (final a in await _all.getActivities())
      if (a.kind == ActivityKind.experience) a,
  ];

  @override
  Future<List<Activity>> search(ActivityQuery query) async => [
    for (final a in await getActivities())
      if (query.matches(a)) a,
  ];

  @override
  Future<Activity?> getActivity(String id) async {
    for (final a in await getActivities()) {
      if (a.id == id) return a;
    }
    return null;
  }
}
