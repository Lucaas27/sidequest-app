import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';

/// Where a [PillChoice] sits. [hero] is for the cobalt hero panel, [tile]
/// is a soft tinted tile on the paper background.
enum PillChoiceStyle { hero, tile }

/// A pill option. Selected state is never shown by colour alone: it also
/// gets a check mark and a heavier outline.
class PillChoice extends StatelessWidget {
  const PillChoice({
    required this.label,
    required this.selected,
    required this.onTap,
    this.style = PillChoiceStyle.hero,
    this.tint = AppColors.lavender,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final PillChoiceStyle style;

  /// Unselected surface colour for [PillChoiceStyle.tile].
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final isTile = style == PillChoiceStyle.tile;
    final Color fill;
    final Color foreground;
    final Color borderColor;
    if (isTile) {
      fill = selected ? AppColors.selectedTint : tint;
      foreground = AppColors.ink;
      borderColor = selected ? AppColors.cobalt : AppColors.transparent;
    } else {
      fill = selected ? AppColors.paper : AppColors.transparent;
      foreground = selected ? AppColors.hero : AppColors.paper;
      borderColor = AppColors.paper;
    }
    final radius = BorderRadius.circular(
      isTile ? AppRadii.tile : AppRadii.pill,
    );
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.labelLarge?.copyWith(color: foreground);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.x12,
            minHeight: AppSpacing.x12,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: Border.all(
                color: borderColor,
                width: isTile ? AppSpacing.ringWidth : AppSpacing.outlineWidth,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(
                      LucideIcons.check,
                      size: AppSpacing.x4,
                      color: foreground,
                    ),
                    const SizedBox(width: AppSpacing.x1),
                  ],
                  Flexible(child: Text(label, style: labelStyle)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Visual variants for [PillButton]. Accent is the orange primary action,
/// primary is cobalt, quiet is outlined on paper, onHero is outlined on the
/// cobalt hero panel.
enum PillButtonVariant { primary, accent, quiet, onHero }

/// A pill button.
class PillButton extends StatelessWidget {
  const PillButton({
    required this.label,
    required this.onPressed,
    this.variant = PillButtonVariant.primary,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final PillButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final (fill, foreground, borderColor) = switch (variant) {
      PillButtonVariant.primary => (
        AppColors.cobalt,
        AppColors.surface,
        AppColors.cobalt,
      ),
      PillButtonVariant.accent => (
        AppColors.tangerine,
        AppColors.ink,
        AppColors.tangerine,
      ),
      PillButtonVariant.quiet => (
        AppColors.transparent,
        AppColors.ink,
        AppColors.ink,
      ),
      PillButtonVariant.onHero => (
        AppColors.transparent,
        AppColors.paper,
        AppColors.paper,
      ),
    };
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.labelLarge?.copyWith(color: foreground);

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.x12,
            minHeight: AppSpacing.x12,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: borderColor,
                width: AppSpacing.outlineWidth,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x6,
                vertical: AppSpacing.x3,
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: labelStyle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of pill options where one is selected at a time.
class SegmentedSelector extends StatelessWidget {
  const SegmentedSelector({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.x2,
      runSpacing: AppSpacing.x2,
      children: [
        for (var i = 0; i < labels.length; i++)
          PillChoice(
            label: labels[i],
            selected: i == selectedIndex,
            onTap: () => onSelected(i),
          ),
      ],
    );
  }
}
