import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sidequest/features/quest_reveal/presentation/quest_illustration.dart';

Future<List<int>> _pixels(int variant) async {
  final recorder = PictureRecorder();
  const size = Size(300, 128);
  roomPainterFor(variant).paint(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(300, 128);
  final data = await image.toByteData();
  return data!.buffer.asUint8List();
}

void main() {
  testWidgets('each anywhere room draws its own composition', (tester) async {
    final rooms = (await tester.runAsync(
      () => Future.wait([_pixels(0), _pixels(1), _pixels(2)]),
    ))!;
    for (var a = 0; a < 3; a++) {
      for (var b = a + 1; b < 3; b++) {
        var differing = 0;
        for (var i = 0; i < rooms[a].length; i += 4) {
          if (rooms[a][i] != rooms[b][i] ||
              rooms[a][i + 1] != rooms[b][i + 1] ||
              rooms[a][i + 2] != rooms[b][i + 2]) {
            differing++;
          }
        }
        // More than a quarter of the pixels differ, so it is not a recolour.
        expect(differing, greaterThan(300 * 128 ~/ 4), reason: '$a vs $b');
      }
    }
  });

  test('sample quests map to distinct rooms', () {
    final variants = {
      QuestIllustration.variantFor('anywhere-sofa-film-school'),
      QuestIllustration.variantFor('anywhere-blind-recipe'),
      QuestIllustration.variantFor('anywhere-ten-minute-sprint'),
    };
    expect(variants.length, 3);
  });
}
