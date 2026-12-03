import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';

/// A pill option. Selected: cobalt fill, white text and a check mark.
/// Unselected: charcoal outline. State is never shown by colour alone.
class PillChoice extends StatelessWidget {
  const PillChoice({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.surface : AppColors.charcoal;
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.labelLarge?.copyWith(color: foreground);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.x12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? AppColors.cobalt : AppColors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: selected ? AppColors.cobalt : AppColors.charcoal,
                width: AppSpacing.outlineWidth,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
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

/// Visual variants for [PillButton], from the design system buttons.
enum PillButtonVariant { primary, accent, quiet }

/// A pill button. Primary is cobalt, accent is tangerine, quiet is outlined.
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
    final (fill, foreground) = switch (variant) {
      PillButtonVariant.primary => (AppColors.cobalt, AppColors.surface),
      PillButtonVariant.accent => (AppColors.tangerine, AppColors.charcoal),
      PillButtonVariant.quiet => (AppColors.transparent, AppColors.charcoal),
    };
    final isQuiet = variant == PillButtonVariant.quiet;
    final borderColor = isQuiet ? AppColors.charcoal : fill;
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
          constraints: const BoxConstraints(minHeight: AppSpacing.x12),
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
              child: Text(label, style: labelStyle),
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
