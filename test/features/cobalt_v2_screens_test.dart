import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_theme.dart';
import 'package:sidequest/features/discover/presentation/discover_controls.dart';
import 'package:sidequest/features/discover/presentation/discover_screen.dart';
import 'package:sidequest/features/quest_reveal/presentation/quest_reveal_screen.dart';

import 'quest_reveal/sample_reveal_quest.dart';

Widget _wrap(Widget child, {EdgeInsets padding = EdgeInsets.zero}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(padding: padding, viewPadding: padding),
      child: child,
    ),
  );
}

Widget _reveal({EdgeInsets padding = EdgeInsets.zero}) {
  return _wrap(
    QuestRevealScreen(
      quest: sampleRevealQuest(),
      onAccept: () {},
      onSave: () {},
      onSkip: () {},
    ),
    padding: padding,
  );
}

void _phone(WidgetTester tester, {double width = 390}) {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void _expectMinSize(WidgetTester tester, Finder finder) {
  final matches = finder.evaluate().length;
  expect(matches, greaterThan(0));
  for (var i = 0; i < matches; i++) {
    final size = tester.getSize(finder.at(i));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  }
}

void _expectOnlyLucideIcons(WidgetTester tester) {
  final icons = tester.widgetList<Icon>(find.byType(Icon));
  expect(icons, isNotEmpty);
  for (final icon in icons) {
    expect(icon.icon?.fontFamily, LucideIcons.check.fontFamily);
  }
}

void main() {
  for (final width in [375.0, 390.0, 430.0]) {
    testWidgets('Discover controls are 44 px or larger at $width', (
      tester,
    ) async {
      _phone(tester, width: width);
      await tester.pumpWidget(_wrap(const DiscoverScreen()));

      _expectMinSize(tester, find.byType(PillChoice));
      _expectMinSize(tester, find.byType(PillButton));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Reveal controls are 44 px or larger at $width', (
      tester,
    ) async {
      _phone(tester, width: width);
      await tester.pumpWidget(_reveal());

      _expectMinSize(tester, find.byType(PillButton));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Discover shows Lucide icons only', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_wrap(const DiscoverScreen()));
    await tester.tap(find.text('Romantic'));
    await tester.pump();

    _expectOnlyLucideIcons(tester);
  });

  testWidgets('Reveal shows Lucide icons only', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_reveal());

    _expectOnlyLucideIcons(tester);
  });

  testWidgets('Discover primary action sits above the bottom inset', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      _wrap(
        const DiscoverScreen(),
        padding: const EdgeInsets.only(top: 47, bottom: 34),
      ),
    );

    final button = tester.getRect(find.byType(PillButton).first);
    expect(button.bottom, lessThanOrEqualTo(844 - 34));
    expect(tester.getTopLeft(find.text('Go off')).dy, greaterThanOrEqualTo(47));
  });

  testWidgets('Reveal Accept sits above the bottom inset', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _reveal(padding: const EdgeInsets.only(top: 47, bottom: 34)),
    );

    final accept = tester.getRect(find.widgetWithText(PillButton, 'Accept'));
    expect(accept.bottom, lessThanOrEqualTo(844 - 34));
    expect(
      tester.getTopLeft(find.text('Anywhere')).dy,
      greaterThanOrEqualTo(47),
    );
  });
}
