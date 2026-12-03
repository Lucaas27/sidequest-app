import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';

void main() {
  int selectedIndex(WidgetTester tester) {
    return tester.widget<IndexedStack>(find.byType(IndexedStack)).index!;
  }

  testWidgets('launches on the Discover tab', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));

    expect(selectedIndex(tester), 0);
    expect(find.text('Discover placeholder'), findsOneWidget);
    expect(find.text('Saved placeholder'), findsNothing);
  });

  testWidgets('switching tabs shows the selected tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();

    expect(selectedIndex(tester), 1);
    expect(find.text('Saved placeholder'), findsOneWidget);
    expect(find.text('Discover placeholder'), findsNothing);

    await tester.tap(find.text('Quest Log'));
    await tester.pumpAndSettle();

    expect(selectedIndex(tester), 2);
    expect(find.text('Quest Log placeholder'), findsOneWidget);

    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();

    expect(selectedIndex(tester), 0);
    expect(find.text('Discover placeholder'), findsOneWidget);
  });
}
