import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/activities/domain/activity.dart';
import 'package:sidequest/features/activities/domain/activity_query.dart';
import 'package:sidequest/features/activities/domain/activity_repository.dart';
import 'package:sidequest/features/discovery/application/filter_controller.dart';
import 'package:sidequest/features/discovery/presentation/mood_quiz_screen.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

import '../activities/experience_samples.dart';

/// A repository with no connection until [online] is set.
class _OfflineRepository implements ActivityRepository {
  bool online = false;
  static const _sample = ExperienceSampleRepository();

  @override
  Future<List<Activity>> getActivities() async {
    if (!online) throw StateError('no network');
    return _sample.getActivities();
  }

  @override
  Future<List<Activity>> search(ActivityQuery query) async {
    if (!online) throw StateError('no network');
    return _sample.search(query);
  }

  @override
  Future<Activity?> getActivity(String id) async => null;
}

Future<void> _pumpShell(WidgetTester tester, ActivityRepository repo) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: AppShell(repository: repo),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(InkResponse), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no network: the feed explains it and Retry loads it', (
    tester,
  ) async {
    final repo = _OfflineRepository();
    await _pumpShell(tester, repo);

    expect(find.byKey(const Key('feedError')), findsOneWidget);
    expect(find.text('Nothing loaded yet'), findsOneWidget);
    expect(find.textContaining('needs a connection the first time'), findsOne);
    expect(find.textContaining('showing saved results'), findsNothing);
    expect(tester.takeException(), isNull);

    repo.online = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('feedError')), findsNothing);
    expect(find.text('Wheel-throwing pottery class'), findsOneWidget);
  });

  testWidgets('no network: Saved and Profile open normally', (tester) async {
    await _pumpShell(tester, _OfflineRepository());

    await _openTab(tester, 'Saved');
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);

    await _openTab(tester, 'Profile');
    expect(find.text('Guest'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no network: the Mood Quiz opens with no error', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MoodQuizScreen(
          filters: FilterController(),
          repository: _OfflineRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('quiz-count')), findsOneWidget);
    expect(find.textContaining('spots match'), findsNothing);
  });
}
