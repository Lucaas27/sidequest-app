import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/market/market_format.dart';
import '../../../core/market/market.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../activities/domain/activity.dart';
import '../../activities/domain/activity_repository.dart';
import '../application/filter_controller.dart';
import 'feed_chip.dart';

/// Quiz mood cards: title, caption, icon and the [FilterOptions.moods] entry
/// each one sets.
const List<({String title, String caption, IconData icon})> _moodCards = [
  (
    title: 'Creative',
    caption: 'Pottery, zines, cooking',
    icon: LucideIcons.palette,
  ),
  (
    title: 'Outdoors',
    caption: 'Kayaks, trails, sunsets',
    icon: LucideIcons.mountain,
  ),
  (
    title: 'Nightlife',
    caption: 'Vinyl bars, indie gigs',
    icon: LucideIcons.music,
  ),
  (
    title: 'Chill & Solo',
    caption: 'Cafes, galleries, walks',
    icon: LucideIcons.coffee,
  ),
];

const Map<String, String> quizMoodFilters = {
  'Creative': 'Creative',
  'Outdoors': 'Outdoors',
  'Nightlife': 'Cozy night',
  'Chill & Solo': 'Solo friendly',
};

/// Budget chip label to [FilterState.maxPrice], in the launch market's
/// currency.
final Map<String, double> quizBudgets = {
  'Free': 0,
  'Under ${formatMoney(25)}': 25,
  '${formatMoney(25)} – ${formatMoney(60)}': 60,
  'Splurge (${formatMoney(60)}+)': 120,
};

/// Distance chip label to [FilterState.maxDistance], in the market's unit.
final Map<String, double> quizDistances = {
  'Walking (${formatDistanceValue(1)})': 1,
  'Nearby (${formatDistanceValue(5)})': 5,
  'Citywide (${formatDistanceValue(15)})': 15,
};

const int _maxMoods = 2;
const int _stepCount = 3;

/// Three-step quiz (mood, budget, distance) that writes its answers into the
/// shared [FilterController] when it finishes.
class MoodQuizScreen extends StatefulWidget {
  const MoodQuizScreen({
    required this.filters,
    required this.repository,
    super.key,
  });

  final FilterController filters;
  final ActivityRepository repository;

  @override
  State<MoodQuizScreen> createState() => _MoodQuizScreenState();
}

class _MoodQuizScreenState extends State<MoodQuizScreen> {
  int _step = 0;
  final Set<String> _moods = {};
  String? _budget;
  String? _distance;
  List<Activity>? _activities;

  @override
  void initState() {
    super.initState();
    widget.repository.getActivities().then(
      (all) {
        if (mounted) setState(() => _activities = all);
      },
      // With no connection the match count stays blank; the quiz still works.
      onError: (Object _) {},
    );
  }

  /// The current filter with every answered part replaced.
  FilterState get _candidate {
    final base = widget.filters.state;
    return base.copyWith(
      moods: _moods.isEmpty
          ? null
          : {for (final m in _moods) quizMoodFilters[m]!},
      maxPrice: _budget == null ? null : quizBudgets[_budget],
      maxDistance: _distance == null ? null : quizDistances[_distance],
    );
  }

  /// Skip records no answer for the current step, then moves on.
  void _skip() {
    switch (_step) {
      case 0:
        _moods.clear();
      case 1:
        _budget = null;
      default:
        _distance = null;
    }
    _next();
  }

  void _next() {
    if (_step < _stepCount - 1) {
      setState(() => _step++);
      return;
    }
    widget.filters.apply(_candidate);
    Navigator.of(context).pop();
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  void _toggleMood(String title) {
    setState(() {
      if (!_moods.remove(title) && _moods.length < _maxMoods) {
        _moods.add(title);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxColumnWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [_header(theme), _progress()],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.x6,
                      AppSpacing.pageMargin,
                      AppSpacing.x6,
                    ),
                    child: switch (_step) {
                      0 => _moodStep(theme),
                      1 => _budgetStep(theme),
                      _ => _distanceStep(theme),
                    },
                  ),
                ),
                _bottomBar(theme, scheme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeData theme) {
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.x2,
      ),
      child: Row(
        children: [
          Semantics(
            container: true,
            button: true,
            label: 'Back',
            child: ExcludeSemantics(
              child: InkResponse(
                key: const Key('quiz-back'),
                onTap: _back,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(LucideIcons.arrowLeft, size: 20),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              'Quick Match',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(color: muted),
            ),
          ),
          Semantics(
            container: true,
            button: true,
            label: 'Skip',
            child: ExcludeSemantics(
              child: InkWell(
                key: const Key('quiz-skip'),
                onTap: _skip,
                borderRadius: BorderRadius.circular(AppRadii.full),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x2,
                      ),
                      child: Text(
                        'Skip',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progress() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageMargin),
      child: Semantics(
        label: 'Progress',
        value: 'Step ${_step + 1} of $_stepCount',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.full),
          child: LinearProgressIndicator(
            key: const Key('quiz-progress'),
            value: (_step + 1) / _stepCount,
            minHeight: 6,
            color: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          ),
        ),
      ),
    );
  }

  Widget _moodStep(ThemeData theme) {
    Widget card(int i) => Expanded(child: _moodCard(theme, _moodCards[i]));
    const gap = SizedBox(width: AppSpacing.x4);
    Widget row(int a, int b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [card(a), gap, card(b)],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "What's your vibe right now?",
          style: theme.textTheme.displayMedium,
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(
          'Pick one or two moods to tailor nearby activities.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.x6),
        row(0, 1),
        const SizedBox(height: AppSpacing.x4),
        row(2, 3),
      ],
    );
  }

  Widget _moodCard(
    ThemeData theme,
    ({String title, String caption, IconData icon}) mood,
  ) {
    final scheme = theme.colorScheme;
    final selected = _moods.contains(mood.title);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: mood.title,
      child: ExcludeSemantics(
        child: Material(
          color: selected
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            key: Key('quiz-mood-${mood.title}'),
            overlayColor: WidgetStatePropertyAll(scheme.surfaceContainerLow),
            onTap: () => _toggleMood(mood.title),
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    mood.icon,
                    size: 24,
                    color: selected
                        ? scheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(mood.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    mood.caption,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chips(
    Iterable<String> labels,
    String? selected,
    ValueChanged<String?> onChanged,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: AppSpacing.x2,
      runSpacing: AppSpacing.x2,
      children: [
        for (final label in labels)
          FeedChip(
            key: Key('quiz-chip-$label'),
            label: label,
            selected: label == selected,
            fill: label == selected
                ? scheme.inverseSurface
                : scheme.surfaceContainerLowest,
            foreground: label == selected
                ? scheme.onInverseSurface
                : scheme.onSurface,
            borderColor: label == selected ? null : scheme.outlineVariant,
            onTap: () => onChanged(label == selected ? null : label),
          ),
      ],
    );
  }

  Widget _budgetStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Budget per person', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.x4),
        _chips(quizBudgets.keys, _budget, (v) => setState(() => _budget = v)),
      ],
    );
  }

  Widget _distanceStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.x2,
          children: [
            Text(
              'How far from ${launchMarket.city}?',
              style: theme.textTheme.titleMedium,
            ),
            Text(
              'GPS active',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x4),
        _chips(
          quizDistances.keys,
          _distance,
          (v) => setState(() => _distance = v),
        ),
      ],
    );
  }

  Widget _bottomBar(ThemeData theme, ColorScheme scheme) {
    final all = _activities;
    final candidate = _candidate;
    final count = all?.where(candidate.matches).length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageMargin,
            vertical: AppSpacing.x4,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                flex: 1,
                fit: FlexFit.loose,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count == null
                          ? ' '
                          : count == 1
                          ? '1 spot matches'
                          : '$count spots match',
                      key: const Key('quiz-count'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium,
                    ),
                    Text(
                      'Updated live',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x4),
              Flexible(
                flex: 2,
                fit: FlexFit.loose,
                child: Semantics(
                  container: true,
                  button: true,
                  label: _step == _stepCount - 1 ? 'Show spots' : 'Next',
                  child: ExcludeSemantics(
                    child: Material(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      child: InkWell(
                        key: const Key('quiz-primary'),
                        onTap: _next,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.x6,
                            ),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                _step == _stepCount - 1 ? 'Show spots' : 'Next',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: scheme.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
