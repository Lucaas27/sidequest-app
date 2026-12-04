import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../discover/presentation/discover_controls.dart';
import '../../quests/domain/quest.dart';
import '../../quests/domain/quest_attributes.dart';
import 'quest_illustration.dart';
import 'ticket_divider.dart';

/// Key on the quest card, so tests can measure it.
const Key questRevealCardKey = Key('questRevealCard');

/// Full-screen quest card with Accept, Save and Skip. Actions are
/// callbacks only; state changes are out of scope (issue #15).
class QuestRevealScreen extends StatelessWidget {
  const QuestRevealScreen({
    required this.quest,
    required this.onAccept,
    required this.onSave,
    required this.onSkip,
    super.key,
  });

  final Quest quest;
  final VoidCallback onAccept;
  final VoidCallback onSave;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = textTheme.titleLarge?.copyWith(color: AppColors.paper);
    final bodyStyle = textTheme.bodyLarge?.copyWith(color: AppColors.paper);
    final captionStyle = textTheme.bodySmall?.copyWith(color: AppColors.paper);
    final bonus = quest.bonusChallenge;

    // Own Material ancestor: the pill buttons use InkWell, which needs one.
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        // The card and its actions scroll together, so Accept follows the
        // content and stays reachable above the bottom inset.
        child: SizedBox.expand(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cobalt reveal panel. Its ticket divider spans the full
                // panel width, so the panel itself has no side padding.
                Container(
                  key: questRevealCardKey,
                  decoration: BoxDecoration(
                    color: AppColors.hero,
                    borderRadius: BorderRadius.circular(AppRadii.panel),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QuestIllustration(
                        category: quest.category,
                        variant: QuestIllustration.variantFor(quest.id),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(
                          AppSpacing.cardPaddingMax,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _CategoryChip(
                              label: _capitalise(quest.category.wireValue),
                            ),
                            const SizedBox(height: AppSpacing.x3),
                            Text(quest.title, style: titleStyle),
                            const SizedBox(height: AppSpacing.x3),
                            Text(quest.description, style: bodyStyle),
                            const SizedBox(height: AppSpacing.x4),
                            Wrap(
                              spacing: AppSpacing.x2,
                              runSpacing: AppSpacing.x2,
                              children: [
                                _InfoPill(
                                  label: _durationLabel(quest.duration),
                                ),
                                _InfoPill(label: _costLabel(quest.costTier)),
                                for (final tag in quest.moodTags)
                                  _InfoPill(label: _capitalise(tag.wireValue)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (bonus != null) ...[
                        const TicketDivider(),
                        Padding(
                          padding: const EdgeInsets.all(
                            AppSpacing.cardPaddingMax,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Bonus', style: captionStyle),
                              const SizedBox(height: AppSpacing.x1),
                              Text(bonus, style: bodyStyle),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        label: 'Accept',
                        variant: PillButtonVariant.accent,
                        expanded: true,
                        onPressed: onAccept,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x3),
                    IconSquareButton(
                      icon: LucideIcons.bookmark,
                      label: 'Save',
                      onPressed: onSave,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                TextLinkButton(label: 'Show me another', onPressed: onSkip),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _durationLabel(DurationRange range) {
    return '${range.minMinutes}–${range.maxMinutes} min';
  }

  static String _costLabel(CostTier tier) {
    return switch (tier) {
      CostTier.free => 'Free',
      CostTier.low => 'Low',
      CostTier.medium => 'Medium',
    };
  }

  static String _capitalise(String value) {
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }
}

/// Orange category chip. Read-only.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.tangerine,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: AppSpacing.x1,
        ),
        child: Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
        ),
      ),
    );
  }
}

/// Quiet pill for duration, cost and mood. Read-only, so it is not a
/// button.
class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.heroQuiet,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x2,
        ),
        child: Text(
          label,
          style: textTheme.labelLarge?.copyWith(color: AppColors.paper),
        ),
      ),
    );
  }
}
