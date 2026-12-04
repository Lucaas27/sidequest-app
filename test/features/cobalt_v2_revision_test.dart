import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_colors.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/discover/presentation/discover_controls.dart';
import 'package:sidequest/features/discover/presentation/discover_screen.dart';
import 'package:sidequest/features/quest_reveal/presentation/quest_reveal_screen.dart';
import 'package:sidequest/features/shell/presentation/app_shell.dart';
import 'package:sidequest/features/quests/domain/quest.dart';
import 'package:sidequest/main.dart';

import 'quest_reveal/sample_reveal_quest.dart';

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.light(), home: child);
}

Widget _reveal({
  Quest? quest,
  VoidCallback? onAccept,
  VoidCallback? onSave,
  VoidCallback? onSkip,
}) {
  return _wrap(
    QuestRevealScreen(
      quest: quest ?? sampleRevealQuest(),
      onAccept: onAccept ?? () {},
      onSave: onSave ?? () {},
      onSkip: onSkip ?? () {},
    ),
  );
}

void _view(WidgetTester tester, double width, [double height = 844]) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void _expectMinSize(WidgetTester tester, Finder finder) {
  expect(finder, findsWidgets);
  for (var i = 0; i < finder.evaluate().length; i++) {
    final size = tester.getSize(finder.at(i));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  }
}

void _expectCentred(WidgetTester tester, Finder finder, double window) {
  final rect = tester.getRect(finder.first);
  expect(rect.width, lessThanOrEqualTo(440));
  expect(rect.left, closeTo(window - rect.right, 1));
}

void main() {
  group('desktop column at 1280', () {
    testWidgets('Discover and the nav share one centred column', (
      tester,
    ) async {
      _view(tester, 1280, 800);
      await tester.pumpWidget(const SidequestApp());

      _expectCentred(tester, find.byType(DiscoverScreen), 1280);
      _expectCentred(tester, find.byType(NavigationBar), 1280);
      expect(
        tester.getRect(find.byType(NavigationBar)).left,
        tester.getRect(find.byType(DiscoverScreen)).left,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Reveal route is in the column, outside is neutral', (
      tester,
    ) async {
      _view(tester, 1280, 800);
      await tester.pumpWidget(const SidequestApp());
      await tester.tap(find.text('Surprise me'));
      await tester.pumpAndSettle();

      _expectCentred(tester, find.byType(QuestRevealScreen), 1280);
      final surface = tester.widget<ColoredBox>(
        find
            .ancestor(
              of: find.byType(Navigator),
              matching: find.byType(ColoredBox),
            )
            .last,
      );
      expect(surface.color, AppColors.desktopSurface);
      expect(tester.takeException(), isNull);
    });

    testWidgets('narrow windows are filled as before', (tester) async {
      _view(tester, 375);
      await tester.pumpWidget(const SidequestApp());

      expect(tester.getSize(find.byType(DiscoverScreen)).width, 375);
    });
  });

  group('Discover', () {
    testWidgets('mood grid has seven equal tiles in rows of four and three', (
      tester,
    ) async {
      _view(tester, 390);
      await tester.pumpWidget(_wrap(const DiscoverScreen()));

      final tiles = find.byType(PillChoice);
      final moods = [
        for (var i = 0; i < tiles.evaluate().length; i++)
          if (tester.widget<PillChoice>(tiles.at(i)).style ==
              PillChoiceStyle.tile)
            tiles.at(i),
      ];
      expect(moods, hasLength(7));
      final rects = [for (final tile in moods) tester.getRect(tile)];
      for (final rect in rects) {
        expect(rect.size, rects.first.size);
        expect(
          find.descendant(
            of: find.byWidget(tester.widget(moods[rects.indexOf(rect)])),
            matching: find.byType(Icon),
          ),
          findsOneWidget,
        );
      }
      for (var i = 1; i < 4; i++) {
        expect(rects[i].top, rects[0].top);
      }
      for (var i = 4; i < 7; i++) {
        expect(rects[i].top, rects[4].top);
        expect(rects[i].left, rects[i - 4].left);
      }
      expect(rects[4].top, greaterThan(rects[0].top));
    });

    testWidgets('mood title uses the headline style and tiles toggle', (
      tester,
    ) async {
      _view(tester, 390);
      await tester.pumpWidget(_wrap(const DiscoverScreen()));

      final title = tester.widget<Text>(find.text("What's the mood?"));
      expect(title.style?.fontFamily, 'SpaceGrotesk');
      expect(title.style?.fontSize, 22);

      final tile = find.widgetWithText(PillChoice, 'Romantic');
      expect(tester.widget<PillChoice>(tile).selected, isFalse);
      await tester.tap(tile);
      await tester.pump();
      expect(tester.widget<PillChoice>(tile).selected, isTrue);
      await tester.tap(tile);
      await tester.pump();
      expect(tester.widget<PillChoice>(tile).selected, isFalse);
    });

    testWidgets('scene section shows drawn quest cards', (tester) async {
      _view(tester, 390);
      await tester.pumpWidget(_wrap(const DiscoverScreen()));

      expect(find.text('A change of scene'), findsOneWidget);
      expect(find.text('Blind recipe swap'), findsOneWidget);
      expect(find.text('Ten-minute tidy sprint'), findsOneWidget);
      expect(find.byType(CustomPaint), findsAtLeastNWidgets(2));
      expect(find.byType(Image), findsNothing);
      expect(find.text('Continue Quest'), findsOneWidget);
    });

    testWidgets('identity: brand, filter button and arrow', (tester) async {
      _view(tester, 390);
      await tester.pumpWidget(_wrap(const DiscoverScreen()));

      final brand = tester.widget<Text>(find.text('Sidequest'));
      expect(brand.style?.fontFamily, 'SpaceGrotesk');
      final filter = find.byTooltip('Filters');
      final size = tester.getSize(filter);
      expect(size.width, size.height);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(find.bySemanticsLabel('Filters'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(PillButton, 'Surprise me'),
          matching: find.byIcon(LucideIcons.arrowRight),
        ),
        findsOneWidget,
      );
      expect(find.text('Find a quest'), findsOneWidget);
    });

    for (final width in [375.0, 390.0, 430.0]) {
      testWidgets('controls are 44 px or larger at $width', (tester) async {
        _view(tester, width);
        await tester.pumpWidget(_wrap(const DiscoverScreen()));

        _expectMinSize(tester, find.byType(IconSquareButton));
        _expectMinSize(tester, find.byType(PillChoice));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('has no Image widgets', (tester) async {
      _view(tester, 390);
      await tester.pumpWidget(_wrap(const DiscoverScreen()));

      expect(find.byType(Image), findsNothing);
    });
  });

  group('Reveal', () {
    testWidgets('actions call their callbacks once each', (tester) async {
      _view(tester, 390);
      var accepted = 0;
      var saved = 0;
      var skipped = 0;
      await tester.pumpWidget(
        _reveal(
          onAccept: () => accepted++,
          onSave: () => saved++,
          onSkip: () => skipped++,
        ),
      );

      expect(
        find.descendant(
          of: find.byTooltip('Save'),
          matching: find.byIcon(LucideIcons.bookmark),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Accept'));
      await tester.tap(find.byTooltip('Save'));
      await tester.tap(find.text('Show me another'));
      await tester.pump();

      expect([accepted, saved, skipped], [1, 1, 1]);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('hero is drawn, not an icon on a block', (tester) async {
      _view(tester, 390);
      await tester.pumpWidget(_reveal());

      expect(
        find.descendant(
          of: find.byKey(questRevealCardKey),
          matching: find.byType(CustomPaint),
        ),
        findsWidgets,
      );
      expect(find.byIcon(LucideIcons.compass), findsNothing);
    });

    for (final width in [375.0, 390.0, 430.0]) {
      testWidgets('Accept follows the card closely at $width', (tester) async {
        _view(tester, width);
        for (final quest in [
          sampleRevealQuest(bonusChallenge: null),
          sampleRevealQuest(),
        ]) {
          await tester.pumpWidget(_reveal(quest: quest));
          await tester.pumpAndSettle();

          final card = tester.getRect(find.byKey(questRevealCardKey));
          final accept = tester.getRect(
            find.widgetWithText(PillButton, 'Accept'),
          );
          expect(accept.top - card.bottom, lessThanOrEqualTo(48));
          expect(accept.width, card.width - 48 - 12);
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('controls are 44 px or larger at $width', (tester) async {
        _view(tester, width);
        await tester.pumpWidget(_reveal());

        _expectMinSize(tester, find.byType(IconSquareButton));
        _expectMinSize(tester, find.byType(TextLinkButton));
        _expectMinSize(tester, find.byType(PillButton));
      });
    }
  });

  group('nav', () {
    testWidgets('third tab is Log and the active colour is cobalt', (
      tester,
    ) async {
      _view(tester, 390);
      await tester.pumpWidget(const MaterialApp(home: AppShell()));

      expect(find.text('Log'), findsOneWidget);
      expect(find.text('Quest Log'), findsNothing);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.indicatorColor, AppColors.cobalt);
      expect(bar.indicatorColor, isNot(AppColors.tangerine));
    });
  });
}
