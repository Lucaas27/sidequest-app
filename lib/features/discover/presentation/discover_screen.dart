import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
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
    final headline = textTheme.displayLarge?.copyWith(color: AppColors.cobalt);
    final headingStyle = textTheme.headlineSmall?.copyWith(
      color: AppColors.charcoal,
    );
    final bodyStyle = textTheme.bodyLarge?.copyWith(color: AppColors.charcoal);

    // Own Material ancestor: the pill controls use InkWell, which needs one.
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Go off', style: headline),
              // Offset second line for the asymmetric headline.
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.x12),
                child: Text('script.', style: headline),
              ),
              const SizedBox(height: AppSpacing.x8),
              const _SectionLabel(text: 'Time'),
              const SizedBox(height: AppSpacing.x2),
              SegmentedSelector(
                labels: _timeLabels,
                selectedIndex: _timeIndex,
                onSelected: _selectTime,
              ),
              const SizedBox(height: AppSpacing.x6),
              const _SectionLabel(text: 'Budget'),
              const SizedBox(height: AppSpacing.x2),
              SegmentedSelector(
                labels: _budgetLabels,
                selectedIndex: _budgetIndex,
                onSelected: _selectBudget,
              ),
              const SizedBox(height: AppSpacing.x6),
              const _SectionLabel(text: 'Mood'),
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
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.x8),
              Wrap(
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x2,
                children: [
                  PillButton(
                    label: 'Find a quest',
                    onPressed: () => _openQuestReveal(context),
                  ),
                  PillButton(
                    label: 'Surprise me',
                    variant: PillButtonVariant.accent,
                    onPressed: () => _openQuestReveal(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x8),
              // Continue Quest placeholder. Sharp corners, tangerine block.
              Container(
                width: double.infinity,
                color: AppColors.tangerine,
                padding: const EdgeInsets.all(AppSpacing.cardPaddingMin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Continue Quest', style: headingStyle),
                    const SizedBox(height: AppSpacing.x2),
                    Text('No active quest yet.', style: bodyStyle),
                  ],
                ),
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
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Text(
      text,
      style: textTheme.labelLarge?.copyWith(color: AppColors.charcoal),
    );
  }
}
