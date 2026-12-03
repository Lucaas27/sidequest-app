import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/main.dart';

void main() {
  testWidgets('app launches on the Discover tab', (WidgetTester tester) async {
    await tester.pumpWidget(const SidequestApp());

    // Discover is the real screen now, so check its headline.
    expect(find.text('Go off'), findsOneWidget);
  });
}
