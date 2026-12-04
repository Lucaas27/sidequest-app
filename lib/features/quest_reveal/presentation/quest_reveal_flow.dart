import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_motion.dart';
import '../../quests/domain/quest.dart';
import 'quest_reveal_screen.dart';

/// Shows quests one at a time. Skip moves to the next quest and wraps
/// back to the first. The current card slides off to one side and the
/// next card slides in from the other. With reduced motion on, the
/// change is instant.
class QuestRevealFlow extends StatefulWidget {
  const QuestRevealFlow({required this.quests, super.key});

  final List<Quest> quests;

  @override
  State<QuestRevealFlow> createState() => _QuestRevealFlowState();
}

class _QuestRevealFlowState extends State<QuestRevealFlow> {
  int _index = 0;

  void _skip() {
    setState(() => _index = (_index + 1) % widget.quests.length);
  }

  @override
  Widget build(BuildContext context) {
    final quest = widget.quests[_index];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : AppMotion.skip,
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      transitionBuilder: (child, animation) {
        // Incoming card enters from the right. Outgoing card (animation
        // runs in reverse) leaves to the left.
        final entering = child.key == ValueKey<String>(quest.id);
        final offset = entering
            ? Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(animation)
            : Tween<Offset>(
                begin: const Offset(-1, 0),
                end: Offset.zero,
              ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: QuestRevealScreen(
        key: ValueKey<String>(quest.id),
        quest: quest,
        // Accept and Save change state in issue #15. Callbacks are no-ops.
        onAccept: () {},
        onSave: () {},
        onSkip: _skip,
      ),
    );
  }
}
