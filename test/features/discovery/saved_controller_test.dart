import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/activities/data/sample_activity_repository.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/discovery/application/saved_controller.dart';

void main() {
  late List<Activity> activities;
  late SavedController controller;

  setUp(() async {
    activities = await const SampleActivityRepository().getActivities();
    controller = SavedController();
  });

  tearDown(() => controller.dispose());

  test('starts empty', () {
    expect(controller.saved, isEmpty);
    expect(controller.isSaved(activities[0].id), isFalse);
  });

  test('toggle saves then unsaves', () {
    controller.toggle(activities[0]);
    expect(controller.isSaved(activities[0].id), isTrue);
    controller.toggle(activities[0]);
    expect(controller.isSaved(activities[0].id), isFalse);
    expect(controller.saved, isEmpty);
  });

  test('keeps the order they were saved in', () {
    controller
      ..toggle(activities[2])
      ..toggle(activities[0])
      ..toggle(activities[1]);
    expect(controller.saved.map((a) => a.id), [
      activities[2].id,
      activities[0].id,
      activities[1].id,
    ]);
  });

  test('remove drops one activity and ignores an absent id', () {
    controller
      ..toggle(activities[0])
      ..toggle(activities[1]);
    controller.remove(activities[0].id);
    expect(controller.saved.map((a) => a.id), [activities[1].id]);
    expect(() => controller.remove('missing'), returnsNormally);
  });

  test('notifies on every change', () {
    var calls = 0;
    controller.addListener(() => calls++);
    controller.toggle(activities[0]);
    expect(calls, 1);
    controller.toggle(activities[0]);
    expect(calls, 2);
    controller.toggle(activities[0]);
    controller.remove(activities[0].id);
    expect(calls, 4);
    controller.remove('missing');
    expect(calls, 4);
  });

  test('the list is unmodifiable', () {
    controller.toggle(activities[0]);
    expect(() => controller.saved.add(activities[1]), throwsUnsupportedError);
    expect(() => controller.saved.clear(), throwsUnsupportedError);
  });
}
