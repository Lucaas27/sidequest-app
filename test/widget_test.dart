import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/main.dart';

void main() {
  testWidgets('app launches on the Discover tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SidequestApp());

    expect(find.text('Discover placeholder'), findsOneWidget);
  });
}
