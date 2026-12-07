import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../activities/domain/activity.dart';
import '../../activities/domain/activity_repository.dart';
import '../application/saved_controller.dart';
import 'activity_format.dart';
import 'host_site_launcher.dart';

/// Activity Detail screen: hero block, facts, host, inclusions, time slots
/// and a booking bar that stays pinned while the content scrolls.
class ActivityDetailScreen extends StatefulWidget {
  const ActivityDetailScreen({
    required this.activity,
    this.saved,
    this.repository,
    this.launcher = const UrlLauncherHostSiteLauncher(),
    super.key,
  });

  final Activity activity;

  /// Shared saved activities. The screen owns its own when none is given.
  final SavedController? saved;

  /// When given, the screen refreshes the activity from it. An activity it no
  /// longer has shows "No longer listed".
  final ActivityRepository? repository;
  final HostSiteLauncher launcher;

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  int _selectedSlot = 0;
  SavedController? _ownSaved;
  late Activity _activity = widget.activity;
  bool _noLongerListed = false;

  SavedController get _saved =>
      widget.saved ?? (_ownSaved ??= SavedController());

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(ActivityDetailScreen old) {
    super.didUpdateWidget(old);
    if (old.activity != widget.activity) {
      _activity = widget.activity;
      _noLongerListed = false;
      _selectedSlot = 0;
      _refresh();
    }
  }

  /// Fetches the current activity. A lookup error keeps what is on screen.
  Future<void> _refresh() async {
    final repository = widget.repository;
    if (repository == null) return;
    final Activity? fresh;
    try {
      fresh = await repository.getActivity(widget.activity.id);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    if (fresh == null) {
      setState(() => _noLongerListed = true);
      return;
    }
    _saved.refresh(fresh);
    setState(() {
      _activity = fresh!;
      _noLongerListed = false;
      if (_selectedSlot >= fresh.timeSlots.length) _selectedSlot = 0;
    });
  }

  void _removeAndLeave() {
    _saved.remove(_activity.id);
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _ownSaved?.dispose();
    super.dispose();
  }

  Future<void> _visitHostSite() async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await widget.launcher.openExternal(
        Uri.parse(_activity.bookingUrl ?? _activity.hostUrl),
      );
    } on Object {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't open the host site")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = _activity;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final slots = activity.timeSlots;
    final barLine = slots.isEmpty
        ? activity.hostName
        : slots[_selectedSlot].timeLabel;
    return Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxColumnWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: AppSpacing.x8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListenableBuilder(
                        listenable: _saved,
                        builder: (context, _) => _Hero(
                          favourite: _saved.isSaved(activity.id),
                          onToggleFavourite: () => _saved.toggle(activity),
                        ),
                      ),
                      if (_noLongerListed)
                        _NoLongerListed(
                          onRemove: _saved.isSaved(activity.id)
                              ? _removeAndLeave
                              : null,
                        ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.pageMargin),
                        child: _Body(
                          activity: activity,
                          selectedSlot: _selectedSlot,
                          onSelectSlot: (i) =>
                              setState(() => _selectedSlot = i),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _BookingBar(
                activity: activity,
                line: barLine,
                onVisit: _visitHostSite,
                scheme: scheme,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoLongerListed extends StatelessWidget {
  const _NoLongerListed({required this.onRemove});

  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.x4,
        AppSpacing.pageMargin,
        0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  'No longer listed',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                'This activity is no longer available. What you see is what '
                'was saved.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(height: AppSpacing.x2),
                OutlinedButton(
                  onPressed: onRemove,
                  child: const Text('Remove from saved'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.favourite, required this.onToggleFavourite});

  final bool favourite;
  final VoidCallback onToggleFavourite;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ColoredBox(
        color: scheme.surfaceContainer,
        child: Stack(
          children: [
            Positioned(
              top: top + AppSpacing.x2,
              left: AppSpacing.x2,
              child: _CircleButton(
                label: 'Back',
                icon: LucideIcons.arrowLeft,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              top: top + AppSpacing.x2,
              right: AppSpacing.x2,
              child: Row(
                children: [
                  _CircleButton(
                    label: 'Share activity',
                    icon: LucideIcons.share,
                    // Stand-in until a share sheet is built.
                    onTap: () {},
                  ),
                  _CircleButton(
                    label: favourite ? 'Remove from saved' : 'Save activity',
                    icon: LucideIcons.heart,
                    toggled: favourite,
                    filled: favourite,
                    onTap: onToggleFavourite,
                  ),
                ],
              ),
            ),
            Positioned(
              right: AppSpacing.x4,
              bottom: AppSpacing.x4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.onSurface,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2 + AppSpacing.x1,
                    vertical: AppSpacing.x1,
                  ),
                  child: Text(
                    '1 / 5',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: scheme.surface),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 40 px circle with a 44 px tap target.
class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.toggled,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool? toggled;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      toggled: toggled,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              // Lucide has no filled glyph, so the saved state fills the
              // circle with the primary colour instead.
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? scheme.primary
                      : scheme.surfaceContainerLowest,
                ),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    icon,
                    size: 20,
                    color: filled ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.activity,
    required this.selectedSlot,
    required this.onSelectSlot,
  });

  final Activity activity;
  final int selectedSlot;
  final ValueChanged<int> onSelectSlot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final muted = textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final priceLabel = activity.price.isFree ? null : formatPrice(activity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.x2,
          runSpacing: AppSpacing.x1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x2 + AppSpacing.x1,
                  vertical: AppSpacing.x1,
                ),
                child: Text(
                  activity.category,
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ),
            Text('★ ${activity.rating}', style: textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(activity.title, style: textTheme.displayMedium),
        const SizedBox(height: AppSpacing.x1),
        Text(
          '${activity.neighbourhood} · ${activity.distanceMiles} mi away',
          style: muted,
        ),
        const SizedBox(height: AppSpacing.x6),
        if (_hasFacts(activity)) ...[
          _FactsCard(activity: activity),
          const SizedBox(height: AppSpacing.x6),
        ],
        _HostRow(activity: activity),
        const SizedBox(height: AppSpacing.x6),
        Text("What you'll do", style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.x2),
        Text(activity.description, style: textTheme.bodyLarge),
        if (activity.inclusions?.isNotEmpty ?? false) ...[
          const SizedBox(height: AppSpacing.x6),
          Text(
            priceLabel == null ? "What's included" : 'Included in $priceLabel',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.x2),
          for (final item in activity.inclusions!)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      LucideIcons.check,
                      size: 20,
                      color: scheme.secondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(child: Text(item, style: textTheme.bodyLarge)),
                ],
              ),
            ),
        ],
        if (activity.timeSlots.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x6),
          Text('Pick a time', style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.x4),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - AppSpacing.x2) / 2;
              return Wrap(
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x2,
                children: [
                  for (var i = 0; i < activity.timeSlots.length; i++)
                    SizedBox(
                      width: tileWidth,
                      child: _SlotTile(
                        slot: activity.timeSlots[i],
                        selected: i == selectedSlot,
                        onTap: () => onSelectSlot(i),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

bool _hasFacts(Activity a) =>
    a.duration != null || a.groupSize != null || a.skillLevel != null;

class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = activity.duration;
    final groupSize = activity.groupSize;
    final skillLevel = activity.skillLevel;
    Widget fact(IconData icon, String label, String value) => Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(height: AppSpacing.x1),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge,
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x2,
          vertical: AppSpacing.x4,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (duration != null)
              fact(LucideIcons.clock, 'Duration', formatDuration(duration)),
            if (groupSize != null)
              fact(LucideIcons.users, 'Group size', '$groupSize max'),
            if (skillLevel != null)
              fact(LucideIcons.chartNoAxesColumn, 'Skill level', skillLevel),
          ],
        ),
      ),
    );
  }
}

class _HostRow extends StatelessWidget {
  const _HostRow({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final border = BorderSide(color: scheme.outlineVariant);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: border, bottom: border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.surfaceContainer,
              ),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  LucideIcons.user,
                  size: 24,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hosted by ${activity.hostName}',
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    activity.neighbourhood,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (activity.hostVerified ?? false) ...[
              const SizedBox(width: AppSpacing.x2),
              Semantics(
                label: 'Verified host',
                child: Icon(
                  LucideIcons.badgeCheck,
                  size: 24,
                  color: scheme.secondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  final TimeSlot slot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? scheme.surfaceContainerLow
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(slot.timeLabel, style: theme.textTheme.titleMedium),
                  if (slot.startsAt != null)
                    Text(
                      formatDate(slot.startsAt!),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  if (slot.spotsLeft != null)
                    Text(
                      '${slot.spotsLeft} spots left',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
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
}

class _BookingBar extends StatelessWidget {
  const _BookingBar({
    required this.activity,
    required this.line,
    required this.onVisit,
    required this.scheme,
  });

  final Activity activity;
  final String line;
  final VoidCallback onVisit;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priceLine = formatPriceLine(activity);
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
          // Wraps under the price on large text scales instead of overflowing.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.x4,
            runSpacing: AppSpacing.x2,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (priceLine != null)
                    Text(
                      priceLine,
                      style: AppTypography.mono.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  Text(
                    line,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: onVisit,
                icon: const Icon(LucideIcons.externalLink, size: 18),
                label: const Text('Visit host site'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
