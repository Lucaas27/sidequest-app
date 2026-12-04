import 'package:lucide_icons_flutter/lucide_icons.dart';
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
    final titleStyle = textTheme.titleLarge?.copyWith(color: AppColors.paper);
    final bodyStyle = textTheme.bodyLarge?.copyWith(color: AppColors.paper);
    final captionStyle = textTheme.bodySmall?.copyWith(color: AppColors.paper);
    final bonus = quest.bonusChallenge;

    // Own Material ancestor: the pill buttons use InkWell, which needs one.
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenMargin),
                // Cobalt reveal panel. Its ticket divider spans the full
                // panel width, so the panel itself has no side padding.
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.hero,
                    borderRadius: BorderRadius.circular(AppRadii.panel),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Colour block standing in for the photo.
                      Container(
                        height: AppSpacing.x16 * 2,
                        color: AppColors.cobalt,
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.compass,
                          size: AppSpacing.x12,
                          color: AppColors.paper,
                        ),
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
              ),
            ),
            // Actions stay pinned inside the safe area, so Accept is always
            // reachable above the home indicator.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.x2,
                AppSpacing.screenMargin,
                AppSpacing.x4,
              ),
              child: Wrap(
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
            ),
          ],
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
