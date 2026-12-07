import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/market/market.dart';
import '../../../core/market/market_format.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../application/filter_controller.dart';
import 'feed_chip.dart';

/// Opens the Filters sheet in defaults mode. It edits [initial] (moods,
/// budget and distance only) and hands the result to [onSave] on Save.
Future<void> showDefaultsSheet(
  BuildContext context, {
  required FilterState initial,
  required void Function(FilterState defaults) onSave,
}) {
  return _showSheet(
    context,
    (_) => FiltersSheet(
      controller: FilterController(),
      countFor: (_) => 0,
      initial: initial,
      onSave: onSave,
    ),
  );
}

/// Opens the Filters sheet. [countFor] gives the number of spots a draft
/// would show, so the dock button stays live while the user edits.
Future<void> showFiltersSheet(
  BuildContext context, {
  required FilterController controller,
  required int Function(FilterState draft) countFor,
}) {
  return _showSheet(
    context,
    (_) => FiltersSheet(controller: controller, countFor: countFor),
  );
}

Future<void> _showSheet(BuildContext context, WidgetBuilder builder) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: scheme.surfaceContainerLow,
    constraints: const BoxConstraints(maxWidth: AppSpacing.maxColumnWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: builder,
  );
}

/// Stitch Filters screen. Edits a draft copy of the applied state; only
/// Show or Clear write to [controller].
class FiltersSheet extends StatefulWidget {
  const FiltersSheet({
    required this.controller,
    required this.countFor,
    this.initial,
    this.onSave,
    super.key,
  });

  /// Defaults mode: the state to start from. Null uses the controller's.
  final FilterState? initial;

  /// Defaults mode: called with the draft on Save. Null is the normal mode.
  final void Function(FilterState draft)? onSave;

  final FilterController controller;
  final int Function(FilterState draft) countFor;

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<FiltersSheet> {
  static final List<(String, double)> _presets = [
    for (final p in launchMarket.pricePresets) (p.label, p.max),
  ];

  late FilterState _draft = widget.initial ?? widget.controller.state;

  bool get _defaultsMode => widget.onSave != null;

  void _edit(FilterState next) => setState(() => _draft = next);

  void _clear() {
    if (!_defaultsMode) widget.controller.reset();
    setState(() => _draft = const FilterState());
  }

  void _apply() {
    final onSave = widget.onSave;
    if (onSave != null) {
      onSave(_draft);
    } else {
      widget.controller.apply(_draft);
    }
    Navigator.of(context).pop();
  }

  Set<String> _toggled(Set<String> set, String value) => {
    for (final v in set)
      if (v != value) v,
    if (!set.contains(value)) value,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = widget.countFor(_draft);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context),
        Divider(height: 1, color: scheme.outlineVariant),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _location(context),
                Divider(height: 1, color: scheme.outlineVariant),
                _price(context),
                Divider(height: 1, color: scheme.outlineVariant),
                _chipSection(
                  context,
                  title: 'Mood & vibe',
                  labels: FilterOptions.moods,
                  isOn: _draft.moods.contains,
                  onTap: (l) =>
                      _edit(_draft.copyWith(moods: _toggled(_draft.moods, l))),
                ),
                if (!_defaultsMode) ...[
                  Divider(height: 1, color: scheme.outlineVariant),
                  _chipSection(
                    context,
                    title: 'When',
                    labels: FilterOptions.whens,
                    isOn: (l) => _draft.when == l,
                    onTap: (l) => _edit(
                      _draft.copyWith(when: () => _draft.when == l ? null : l),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        _dock(context, count),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x2,
        AppSpacing.x2,
        AppSpacing.pageMargin,
        AppSpacing.x2,
      ),
      child: Row(
        children: [
          Semantics(
            container: true,
            button: true,
            label: 'Close filters',
            child: ExcludeSemantics(
              child: InkResponse(
                key: const Key('sheet-close'),
                onTap: () => Navigator.of(context).pop(),
                radius: 22,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          LucideIcons.x,
                          size: 20,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              _defaultsMode ? 'Your vibe defaults' : 'Filters',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
          ),
          Semantics(
            container: true,
            button: true,
            label: 'Clear all',
            child: ExcludeSemantics(
              child: InkWell(
                key: const Key('sheet-clear-all'),
                onTap: _clear,
                borderRadius: BorderRadius.circular(AppRadii.full),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x2,
                      ),
                      child: Text(
                        'Clear all',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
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

  Widget _sectionTitle(BuildContext context, String title, Widget? trailing) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.x2),
          Flexible(child: trailing),
        ],
      ],
    );
  }

  Widget _value(BuildContext context, String text) => Text(
    text,
    style: AppTypography.mono.copyWith(
      color: Theme.of(context).colorScheme.primary,
    ),
  );

  Widget _chip(
    BuildContext context,
    String label, {
    required bool on,
    required VoidCallback onTap,
    double horizontalPadding = AppSpacing.x4,
    Key? key,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return FeedChip(
      key: key ?? Key('sheet-$label'),
      label: label,
      selected: on,
      fill: on ? scheme.onSurface : scheme.surfaceContainerLowest,
      foreground: on ? scheme.surface : scheme.onSurface,
      borderColor: on ? null : scheme.outlineVariant,
      horizontalPadding: horizontalPadding,
      onTap: onTap,
    );
  }

  Widget _chipSection(
    BuildContext context, {
    required String title,
    required List<String> labels,
    required bool Function(String) isOn,
    required void Function(String) onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(context, title, null),
          const SizedBox(height: AppSpacing.x4),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: [
              for (final l in labels)
                _chip(context, l, on: isOn(l), onTap: () => onTap(l)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _location(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final distance = _draft.maxDistance.roundToDouble();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            context,
            'Location',
            Text(
              '${launchMarket.city}, UK',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          if (!_defaultsMode) ...[
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: [
                for (final n in FilterOptions.neighbourhoods)
                  _chip(
                    context,
                    n,
                    on: _draft.neighbourhoods.contains(n),
                    onTap: () => _edit(
                      _draft.copyWith(
                        neighbourhoods: _toggled(_draft.neighbourhoods, n),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.x4),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Max distance', style: theme.textTheme.labelLarge),
              _value(context, formatDistanceValue(distance)),
            ],
          ),
          Semantics(
            container: true,
            label: 'Max distance',
            child: Slider(
              key: const Key('sheet-distance'),
              value: _draft.maxDistance,
              min: launchMarket.minDistance,
              max: launchMarket.maxDistance,
              divisions: launchMarket.distanceDivisions,
              semanticFormatterCallback: (v) =>
                  spokenDistanceValue(v.roundToDouble()),
              onChanged: (v) => _edit(_draft.copyWith(maxDistance: v)),
            ),
          ),
        ],
      ),
    );
  }

  String _priceLabel(double v) {
    if (v == 0) return 'Free only';
    if (v == FilterOptions.defaultPrice) return 'Any price';
    return 'Up to '
        '${formatMoney(v.roundToDouble(), currency: _draft.currency)}';
  }

  Widget _price(BuildContext context) {
    final price = _draft.maxPrice;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            context,
            'Price range',
            _value(context, _priceLabel(price)),
          ),
          Semantics(
            container: true,
            label: 'Max price',
            child: Slider(
              key: const Key('sheet-price'),
              value: price,
              min: 0,
              max: launchMarket.maxPrice,
              divisions: launchMarket.priceDivisions,
              semanticFormatterCallback: _priceLabel,
              onChanged: (v) => _edit(_draft.copyWith(maxPrice: v)),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < _presets.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: _chip(
                    context,
                    _presets[i].$1,
                    key: Key('price-${_presets[i].$1}'),
                    horizontalPadding: AppSpacing.x2,
                    on: price == _presets[i].$2,
                    onTap: () => _edit(
                      _draft.copyWith(
                        maxPrice: price == _presets[i].$2
                            ? FilterOptions.defaultPrice
                            : _presets[i].$2,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _dock(BuildContext context, int count) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.x4),
          child: Row(
            children: [
              FeedChip(
                key: const Key('sheet-clear'),
                label: 'Clear',
                fill: scheme.surfaceContainerLow,
                foreground: scheme.onSurface,
                borderColor: scheme.outlineVariant,
                onTap: _clear,
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: FeedChip(
                  key: const Key('sheet-apply'),
                  label: _defaultsMode
                      ? 'Save defaults'
                      : count == 1
                      ? 'Show 1 spot'
                      : 'Show $count spots',
                  fill: scheme.primary,
                  foreground: scheme.onPrimary,
                  onTap: _apply,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
