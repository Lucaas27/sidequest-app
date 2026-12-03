import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../quests/domain/quest.dart';
import 'quest_reveal_flow.dart';

/// Route that opens Quest Reveal full screen. The card slides up and
/// fades in. When [reduceMotion] is true, the route appears instantly.
PageRouteBuilder<void> questRevealRoute({
  required List<Quest> quests,
  required bool reduceMotion,
}) {
  final duration = reduceMotion ? Duration.zero : AppMotion.reveal;

  return PageRouteBuilder<void>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, animation, secondaryAnimation) {
      return QuestRevealFlow(quests: quests);
    },
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.curve,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: AppMotion.revealOffset,
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
