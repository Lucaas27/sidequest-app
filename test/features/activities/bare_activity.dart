import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';

/// An activity with every optional field null, as a thin provider returns.
const bareActivity = Activity(
  id: 'bare',
  title: 'Bare minimum walk',
  category: 'Outdoors',
  neighbourhood: 'Old Town',
  latitude: 37.77,
  longitude: -122.42,
  distanceMiles: 1.5,
  rating: 4.2,
  hostName: 'Town Walks',
  hostUrl: 'https://example.com/walks',
  description: 'A short walk.',
);

class BareRepository implements ActivityRepository {
  const BareRepository();

  @override
  Future<List<Activity>> getActivities() async => [bareActivity];

  @override
  Future<List<Activity>> search(ActivityQuery query) async => [
    if (query.matches(bareActivity)) bareActivity,
  ];

  @override
  Future<Activity?> getActivity(String id) async =>
      id == bareActivity.id ? bareActivity : null;
}
