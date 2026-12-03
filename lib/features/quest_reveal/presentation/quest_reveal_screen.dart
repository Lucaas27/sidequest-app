import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../discover/presentation/discover_controls.dart';
import '../../quests/domain/quest.dart';
import '../../quests/domain/quest_attributes.dart';
import 'ticket_divider.dart';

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
    final titleStyle = textTheme.displayLarge?.copyWith(
      color: AppColors.cobalt,
    );
    final bodyStyle = textTheme.bodyLarge?.copyWith(color: AppColors.charcoal);
    final captionStyle = textTheme.bodySmall?.copyWith(
      color: AppColors.charcoal,
    );
    final bonus = quest.bonusChallenge;

    // Own Material ancestor: the pill buttons use InkWell, which needs one.
    return Material(
      color: AppColors.offWhite,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sharp-cornered quest card. Its ticket divider spans the
              // full card width, so the card itself has no side padding.
              Container(
                color: AppColors.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.cardPaddingMax),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(quest.title, style: titleStyle),
                          const SizedBox(height: AppSpacing.x3),
                          Text(quest.description, style: bodyStyle),
                          const SizedBox(height: AppSpacing.x4),
                          Wrap(
                            spacing: AppSpacing.x2,
                            runSpacing: AppSpacing.x2,
                            children: [
                              _InfoPill(label: _durationLabel(quest.duration)),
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
              const SizedBox(height: AppSpacing.x8),
              Wrap(
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x2,
                children: [
                  PillButton(
                    label: 'Accept',
                    variant: PillButtonVariant.accent,
                    onPressed: onAccept,
                  ),
                  PillButton(
                    label: 'Save',
                    variant: PillButtonVariant.quiet,
                    onPressed: onSave,
                  ),
                  PillButton(
                    label: 'Skip',
                    variant: PillButtonVariant.quiet,
                    onPressed: onSkip,
                  ),
                ],
              ),
            ],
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

/// Outlined pill for duration, cost and mood. Read-only, so it is not a
/// button. Charcoal outline and text.
class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: AppColors.charcoal,
          width: AppSpacing.outlineWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x2,
        ),
        child: Text(
          label,
          style: textTheme.labelLarge?.copyWith(color: AppColors.charcoal),
        ),
      ),
    );
  }
}
