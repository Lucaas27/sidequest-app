import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/main.dart';

void main() {
  testWidgets('shows the app name', (WidgetTester tester) async {
    await tester.pumpWidget(const SidequestApp());

    expect(find.text('Sidequest'), findsOneWidget);
  });
}
