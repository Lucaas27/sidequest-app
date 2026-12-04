import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../quest_reveal/presentation/quest_illustration.dart';
import '../../quest_reveal/presentation/quest_reveal_route.dart';
import '../../quests/data/sample_quests.dart';
import '../../quests/domain/quest.dart';
import '../../quests/domain/quest_attributes.dart';
import 'discover_controls.dart';

/// Discover layout with sample data only. Filtering and quest picking
/// are out of scope here (issues #12 and #14).
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  // Sample labels. Budget labels follow CostTier order.
  static const List<String> _timeLabels = ['Under 1 hr', '1–3 hrs', '3+ hrs'];
  static const List<String> _budgetLabels = ['Free', 'Low', 'Medium'];
  static const List<Color> _moodTints = [
    AppColors.lavender,
    AppColors.peach,
    AppColors.sand,
  ];
  static const Map<MoodTag, IconData> _moodIcons = {
    MoodTag.chilled: LucideIcons.coffee,
    MoodTag.playful: LucideIcons.partyPopper,
    MoodTag.adventurous: LucideIcons.mountain,
    MoodTag.romantic: LucideIcons.heart,
    MoodTag.curious: LucideIcons.search,
    MoodTag.creative: LucideIcons.palette,
    MoodTag.energetic: LucideIcons.zap,
  };
  static const int _moodColumns = 4;

  int _timeIndex = 0;
  int _budgetIndex = 0;
  final Set<MoodTag> _moods = {};

  void _selectTime(int index) => setState(() => _timeIndex = index);

  void _selectBudget(int index) => setState(() => _budgetIndex = index);

  void _toggleMood(MoodTag tag) {
    setState(() {
      if (!_moods.remove(tag)) _moods.add(tag);
    });
  }

  // Filtering and picking are out of scope (#12, #14): both buttons open
  // the sample list at its first quest for now.
  void _openQuestReveal(BuildContext context) {
    Navigator.of(context).push(
      questRevealRoute(
        quests: sampleQuests(),
        reduceMotion: MediaQuery.disableAnimationsOf(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final headline = textTheme.displayLarge?.copyWith(color: AppColors.paper);
    final sceneQuests = sampleQuests().skip(1).take(2).toList();

    // Own Material ancestor: the pill controls use InkWell, which needs one.
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sidequest',
                style: textTheme.headlineSmall?.copyWith(color: AppColors.hero),
              ),
              const SizedBox(height: AppSpacing.x4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.cardPaddingMax),
                decoration: BoxDecoration(
                  color: AppColors.hero,
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Go off', style: headline),
                    Text('script.', style: headline),
                    const SizedBox(height: AppSpacing.x6),
                    const _SectionLabel(text: 'Time', color: AppColors.paper),
                    const SizedBox(height: AppSpacing.x2),
                    SegmentedSelector(
                      labels: _timeLabels,
                      selectedIndex: _timeIndex,
                      onSelected: _selectTime,
                    ),
                    const SizedBox(height: AppSpacing.x4),
                    const _SectionLabel(text: 'Budget', color: AppColors.paper),
                    const SizedBox(height: AppSpacing.x2),
                    SegmentedSelector(
                      labels: _budgetLabels,
                      selectedIndex: _budgetIndex,
                      onSelected: _selectBudget,
                    ),
                    const SizedBox(height: AppSpacing.x6),
                    Row(
                      children: [
                        // Visual only: filtering is out of scope (#12).
                        IconSquareButton(
                          icon: LucideIcons.slidersHorizontal,
                          label: 'Filters',
                          variant: PillButtonVariant.onHero,
                          onPressed: () {},
                        ),
                        const SizedBox(width: AppSpacing.x3),
                        Expanded(
                          child: PillButton(
                            label: 'Surprise me',
                            variant: PillButtonVariant.accent,
                            trailingIcon: LucideIcons.arrowRight,
                            expanded: true,
                            onPressed: () => _openQuestReveal(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x3),
                    PillButton(
                      label: 'Find a quest',
                      variant: PillButtonVariant.onHero,
                      expanded: true,
                      onPressed: () => _openQuestReveal(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x8),
              Text(
                "What's the mood?",
                style: textTheme.headlineSmall?.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.x3),
              _MoodGrid(
                moods: _moods,
                tints: _moodTints,
                icons: _moodIcons,
                columns: _moodColumns,
                onToggle: _toggleMood,
              ),
              const SizedBox(height: AppSpacing.x8),
              Text(
                'A change of scene',
                style: textTheme.headlineSmall?.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.x3),
              for (var i = 0; i < sceneQuests.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.x4),
                _SceneCard(quest: sceneQuests[i], variant: i),
              ],
              const SizedBox(height: AppSpacing.x6),
              const _ContinueRow(),
            ],
          ),
        ),
      ),
    );
  }

  static String _capitalise(String value) {
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Text(text, style: textTheme.labelLarge?.copyWith(color: color));
  }
}

/// Mood tiles in equal columns. Seven moods fill a row of four, then a row
/// of three at the same tile width.
class _MoodGrid extends StatelessWidget {
  const _MoodGrid({
    required this.moods,
    required this.tints,
    required this.icons,
    required this.columns,
    required this.onToggle,
  });

  final Set<MoodTag> moods;
  final List<Color> tints;
  final Map<MoodTag, IconData> icons;
  final int columns;
  final ValueChanged<MoodTag> onToggle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.x2;
        final tileWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tag in MoodTag.values)
              SizedBox(
                width: tileWidth,
                child: PillChoice(
                  label: _DiscoverScreenState._capitalise(tag.wireValue),
                  selected: moods.contains(tag),
                  onTap: () => onToggle(tag),
                  style: PillChoiceStyle.tile,
                  tint: tints[tag.index % tints.length],
                  icon: icons[tag],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Quest card for the scene section: a drawn illustration over a tinted
/// caption with category, title and duration. Display only.
class _SceneCard extends StatelessWidget {
  const _SceneCard({required this.quest, required this.variant});

  final Quest quest;
  final int variant;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isExplore = quest.category == QuestCategory.explore;
    final range = quest.duration;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuestIllustration(
            category: quest.category,
            variant: variant,
            height: 128,
          ),
          Container(
            color: isExplore ? AppColors.lavender : AppColors.peach,
            padding: const EdgeInsets.all(AppSpacing.cardPaddingMin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_DiscoverScreenState._capitalise(quest.category.wireValue)}'
                  ' · ${range.minMinutes}–${range.maxMinutes} min',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  quest.title,
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact secondary row: there is no active quest yet.
class _ContinueRow extends StatelessWidget {
  const _ContinueRow();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.cardPaddingMin,
        vertical: AppSpacing.x3,
      ),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadii.tile),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.compass, color: AppColors.ink),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Continue Quest',
                  style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                ),
                Text(
                  'No active quest yet.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
