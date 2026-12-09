import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';
import 'package:sidequest/features/shell/data/app_update_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpShell(WidgetTester tester, {double width = 390}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.light(), home: const AppShell()),
  );
  await tester.pumpAndSettle();
}

class FakeUpdateClient implements AppUpdateClient {
  FakeUpdateClient(this.result);
  final Future<AppUpdateInfo> Function() result;
  @override
  Future<AppUpdateInfo> fetch() => result();
}

void main() {
  const labels = ['Explore', 'Mood Quiz', 'Saved', 'Profile'];

  testWidgets('blocks old builds and shows a dismissible banner once', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppShell(
          buildNumber: 2,
          updateClient: FakeUpdateClient(
            () async => const AppUpdateInfo(minBuild: 3, latestBuild: 4),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Update Sidequest'), findsOneWidget);
    expect(find.text('Update now'), findsOneWidget);
  });

  testWidgets('shows and remembers dismissal of an optional update banner', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppShell(
          buildNumber: 2,
          updateClient: FakeUpdateClient(
            () async => const AppUpdateInfo(minBuild: 1, latestBuild: 4),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A new Sidequest update is available.'), findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss update'));
    await tester.pumpAndSettle();
    expect(find.text('A new Sidequest update is available.'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppShell(
          buildNumber: 2,
          updateClient: FakeUpdateClient(
            () async => const AppUpdateInfo(minBuild: 1, latestBuild: 4),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A new Sidequest update is available.'), findsNothing);
  });

  testWidgets('a failed update check leaves the app available', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppShell(
          updateClient: FakeUpdateClient(
            () async => throw StateError('offline'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('All spots'), findsOneWidget);
    expect(find.text('Update Sidequest'), findsNothing);
  });

  Color? labelColor(WidgetTester tester, String label) => tester
      .widget<Text>(
        find.descendant(
          of: find.byType(InkResponse),
          matching: find.text(label),
        ),
      )
      .style
      ?.color;

  testWidgets('shows four nav labels in order, Explore selected', (
    tester,
  ) async {
    await pumpShell(tester);
    final primary = AppTheme.light().colorScheme.primary;

    final texts = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(InkResponse),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .toList();
    expect(texts, labels);
    expect(labelColor(tester, 'Explore'), primary);
    expect(labelColor(tester, 'Saved'), isNot(primary));
    expect(find.text('Explore placeholder'), findsNothing);
    expect(find.text('All spots'), findsOneWidget);
  });

  testWidgets('tapping each tab selects it and shows its screen', (
    tester,
  ) async {
    await pumpShell(tester);
    final primary = AppTheme.light().colorScheme.primary;

    for (final label in labels.skip(1)) {
      await tester.tap(
        find.descendant(
          of: find.byType(InkResponse),
          matching: find.text(label),
        ),
      );
      await tester.pump();

      expect(labelColor(tester, label), primary);
      final isPlaceholder = label == 'Mood Quiz';
      expect(
        find.text('$label placeholder'),
        isPlaceholder ? findsOneWidget : findsNothing,
      );
      for (final other in labels.skip(1).where((l) => l != label)) {
        expect(labelColor(tester, other), isNot(primary));
        expect(find.text('$other placeholder'), findsNothing);
      }
    }
  });

  testWidgets('header has the Loop mark, wordmark and motto', (tester) async {
    await pumpShell(tester);

    expect(find.text('Sidequest'), findsOneWidget);
    expect(find.text('Go Off Script.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.bySemanticsLabel('Sidequest logo'),
        matching: find.byType(CustomPaint),
      ),
      findsWidgets,
    );
  });

  testWidgets('column is 430 wide on a wide window', (tester) async {
    await pumpShell(tester, width: 1200);

    expect(tester.getSize(find.byKey(const Key('shellColumn'))).width, 430);
  });

  testWidgets('column fills a 375 wide window', (tester) async {
    await pumpShell(tester, width: 375);

    expect(tester.getSize(find.byKey(const Key('shellColumn'))).width, 375);
  });
}
