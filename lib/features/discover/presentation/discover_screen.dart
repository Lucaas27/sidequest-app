import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../quest_reveal/presentation/quest_reveal_route.dart';
import '../../quests/data/sample_quests.dart';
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
    final featured = sampleQuests()[1];

    // Own Material ancestor: the pill controls use InkWell, which needs one.
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    // Offset second line for the asymmetric headline.
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.x12),
                      child: Text('script.', style: headline),
                    ),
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
                    Wrap(
                      spacing: AppSpacing.x2,
                      runSpacing: AppSpacing.x2,
                      children: [
                        PillButton(
                          label: 'Surprise me',
                          variant: PillButtonVariant.accent,
                          onPressed: () => _openQuestReveal(context),
                        ),
                        PillButton(
                          label: 'Find a quest',
                          variant: PillButtonVariant.onHero,
                          onPressed: () => _openQuestReveal(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x8),
              const _SectionLabel(text: 'Mood', color: AppColors.ink),
              const SizedBox(height: AppSpacing.x2),
              Wrap(
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x2,
                children: [
                  for (final tag in MoodTag.values)
                    PillChoice(
                      label: _capitalise(tag.wireValue),
                      selected: _moods.contains(tag),
                      onTap: () => _toggleMood(tag),
                      style: PillChoiceStyle.tile,
                      tint: _moodTints[tag.index % _moodTints.length],
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.x8),
              const _FeaturedCard(
                surface: AppColors.peach,
                icon: LucideIcons.compass,
                title: 'Continue Quest',
                body: 'No active quest yet.',
              ),
              const SizedBox(height: AppSpacing.x4),
              _FeaturedCard(
                surface: AppColors.periwinkle,
                icon: LucideIcons.sparkles,
                title: featured.title,
                body: featured.description,
              ),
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

/// Featured card on a soft surface. A colour block with an outline icon
/// stands in for imagery.
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    required this.surface,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Color surface;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.cardPaddingMin),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSpacing.x12,
            height: AppSpacing.x12,
            decoration: BoxDecoration(
              color: AppColors.heroQuiet,
              borderRadius: BorderRadius.circular(AppRadii.tile),
            ),
            child: Icon(icon, color: AppColors.ink),
          ),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  body,
                  style: textTheme.bodyLarge?.copyWith(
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
