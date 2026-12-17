import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/market/market_format.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/wording/connection_wording.dart';
import '../../../core/theme/app_spacing.dart';
import '../../activities/domain/activity.dart';
import '../../activities/data/api_activity_repository.dart';
import '../../activities/domain/activity_repository.dart';
import '../application/saved_controller.dart';
import 'activity_format.dart';
import 'activity_image.dart';
import 'host_site_launcher.dart';

/// Activity Detail screen: hero block, facts, host, inclusions, time slots
/// and a booking bar that stays pinned while the content scrolls.
class ActivityDetailScreen extends StatefulWidget {
  const ActivityDetailScreen({
    required this.activity,
    this.saved,
    this.distanceFromCity,
    this.repository,
    this.launcher = const UrlLauncherHostSiteLauncher(),
    super.key,
  });

  final Activity activity;

  /// Shared saved activities. The screen owns its own when none is given.
  final SavedController? saved;

  /// Set when the phone's position is not used: distances are then measured
  /// from the middle of this city, not from the person.
  final String? distanceFromCity;

  /// When given, the screen refreshes the activity from it. Only a confirmed
  /// removal shows "No longer listed". A failed lookup keeps the details and
  /// offers a retry.
  final ActivityRepository? repository;
  final HostSiteLauncher launcher;

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  int _selectedSlot = 0;
  DateTime? _selectedDay;
  SavedController? _ownSaved;
  late Activity _activity = widget.activity;
  bool _noLongerListed = false;
  bool _loading = false;
  bool _error = false;
  bool _offline = false;
  DateTime? _cachedAt;
  bool _unverified = false;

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
      _error = false;
      _selectedSlot = 0;
      _selectedDay = null;
      _refresh();
    }
  }

  /// Fetches the current activity in the background. The details already in
  /// hand stay on screen the whole time. Only a null answer (the provider says
  /// it is gone) marks the activity removed.
  Future<void> _refresh() async {
    final repository = widget.repository;
    if (repository == null) return;
    setState(() {
      _loading = true;
      _error = false;
      _unverified = false;
    });
    final Activity? fresh;
    try {
      fresh = await repository.getActivity(widget.activity.id);
    } on ActivityLookupUnsupported {
      if (mounted) {
        setState(() {
          _loading = false;
          _unverified = true;
        });
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
      return;
    }
    if (!mounted) return;
    _loading = false;
    final offline = repository is ApiActivityRepository && repository.offline;
    _offline = offline;
    _cachedAt = offline ? repository.cachedAt : null;
    // An answer from the phone's own copy says nothing about the host, so it
    // never marks the activity removed.
    if (fresh == null && !offline) {
      setState(() => _noLongerListed = true);
      return;
    }
    if (fresh == null) {
      setState(() {});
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
        const SnackBar(
          content: Text(ConnectionWording.hostSiteNeedsConnection),
        ),
      );
    }
  }

  Future<void> _copyActivityLink() async {
    final link = _shareableLink(_activity);
    if (link == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: '${_activity.title}\n$link'));
      messenger.showSnackBar(
        const SnackBar(content: Text('Activity link copied')),
      );
    } on Object {
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't copy activity link")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = _activity;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final days = slotDays(activity.timeSlots);
    final day = days.contains(_selectedDay) ? _selectedDay : days.firstOrNull;
    final visible = visibleSlotIndices(activity.timeSlots, day);
    final slot = visible.contains(_selectedSlot)
        ? _selectedSlot
        : visible.firstOrNull;
    final barLine = slot == null
        ? activity.hostName
        : slotLabel(context, activity.timeSlots[slot], withDate: true);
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
              if (_loading)
                const LinearProgressIndicator(
                  key: Key('detailLoading'),
                  minHeight: 2,
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: AppSpacing.x8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListenableBuilder(
                        listenable: _saved,
                        builder: (context, _) => _Hero(
                          activity: activity,
                          showPhotoCounter:
                              activity.source == null ||
                              activity.source == 'sample',
                          favourite: _saved.isSaved(activity.id),
                          onCopyLink: _shareableLink(activity) == null
                              ? null
                              : _copyActivityLink,
                          onToggleFavourite: () => _saved.toggle(activity),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.pageMargin),
                        child: _Body(
                          activity: activity,
                          distanceFromCity: widget.distanceFromCity,
                          note: _StatusNote(
                            removed: _noLongerListed,
                            failed: _error,
                            unverified: _unverified,
                            offline: _offline,
                            cachedAt: _cachedAt,
                            host: _hostLabel(activity),
                            onRetry: _refresh,
                            onRemove: _saved.isSaved(activity.id)
                                ? _removeAndLeave
                                : null,
                          ),
                          days: days,
                          selectedDay: day,
                          visibleSlots: visible,
                          selectedSlot: slot,
                          onSelectDay: (d) => setState(() {
                            _selectedDay = d;
                            _selectedSlot = -1;
                          }),
                          onSelectSlot: (i) =>
                              setState(() => _selectedSlot = i),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!_noLongerListed && _hasDestination(activity))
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

/// One short inline note under the event facts. Nothing here blocks the page.
class _StatusNote extends StatelessWidget {
  const _StatusNote({
    required this.removed,
    required this.failed,
    required this.unverified,
    required this.offline,
    required this.cachedAt,
    required this.host,
    required this.onRetry,
    required this.onRemove,
  });

  final bool removed;
  final bool failed;
  final bool unverified;
  final bool offline;
  final DateTime? cachedAt;
  final String host;
  final VoidCallback onRetry;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final String text;
    String? lead;
    IconData icon = LucideIcons.info;
    if (removed) {
      lead = 'No longer listed';
      text = 'The host no longer returns this activity, so it may have been removed.';
      icon = LucideIcons.circleAlert;
    } else if (failed) {
      text =
          "Couldn't check for the latest details. "
          '${ConnectionWording.savedEarlier(context, null)}';
    } else if (unverified) {
      text = 'Check availability on $host';
    } else if (offline) {
      text = ConnectionWording.savedEarlier(context, cachedAt);
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x4),
      child: Row(
        key: const Key('statusNote'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Semantics(
              liveRegion: removed || failed,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (lead != null)
                    Text(lead, style: theme.textTheme.titleSmall),
                  Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if ((failed || offline) && !removed)
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          if (removed && onRemove != null)
            TextButton(
              onPressed: onRemove,
              child: const Text('Remove from saved'),
            ),
        ],
      ),
    );
  }
}

/// Largest frame, in logical pixels, the detail hero draws a provider photo in.
/// Provider photos are often small (a few hundred pixels), so the frame is
/// capped in width and height and centred. The hero's own height does not
/// stretch the photo.
const double _providerPhotoMaxWidth = 300;
const double _providerPhotoMaxHeight = 180;

/// Width over height of the hero when the activity has no photo.
const double _noPhotoHeroRatio = 3;

/// A venue name longer than this many characters is shown on its own row.
const int longVenueLength = 24;

/// Titles longer than this many characters use a smaller heading, so a long
/// title does not fill a small phone screen.
const int longTitleLength = 60;

class _Hero extends StatelessWidget {
  const _Hero({
    required this.activity,
    required this.favourite,
    required this.onToggleFavourite,
    required this.showPhotoCounter,
    required this.onCopyLink,
  });

  final Activity activity;
  final bool favourite;
  final bool showPhotoCounter;
  final VoidCallback onToggleFavourite;
  final VoidCallback? onCopyLink;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    return AspectRatio(
      // Without a photo the block only holds the buttons and a placeholder
      // icon, so it is shorter and leaves room for the title.
      aspectRatio: activity.imageUrl == null ? _noPhotoHeroRatio : 5 / 3,
      child: ColoredBox(
        color: scheme.surfaceContainer,
        child: Stack(
          children: [
            Positioned.fill(
              child: Center(
                child: activity.imageUrl == null
                    ? SizedBox.expand(child: ActivityImage(activity: activity))
                    : ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _providerPhotoMaxWidth,
                          maxHeight: _providerPhotoMaxHeight,
                        ),
                        child: AspectRatio(
                          aspectRatio: 5 / 3,
                          child: ActivityImage(activity: activity),
                        ),
                      ),
              ),
            ),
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
                  if (onCopyLink != null)
                    TextButton.icon(
                      onPressed: onCopyLink,
                      style: TextButton.styleFrom(
                        backgroundColor: scheme.surfaceContainerLowest,
                        foregroundColor: scheme.onSurface,
                        minimumSize: const Size(0, 44),
                      ),
                      icon: const Icon(LucideIcons.share, size: 20),
                      label: const Text('Copy link'),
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
            if (activity.imageCredit case final credit? when credit.isNotEmpty)
              Positioned(
                left: AppSpacing.x4,
                bottom: AppSpacing.x4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest.withValues(alpha: .92),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x2,
                      vertical: AppSpacing.x1,
                    ),
                    child: Text(
                      'Photo: $credit',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ),
              ),
            if (showPhotoCounter)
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
    required this.note,
    required this.distanceFromCity,
    required this.days,
    required this.selectedDay,
    required this.visibleSlots,
    required this.selectedSlot,
    required this.onSelectDay,
    required this.onSelectSlot,
  });

  final Activity activity;
  final Widget note;
  final String? distanceFromCity;

  /// The dates that have time slots, earliest first. Empty when no slot has a
  /// date.
  final List<DateTime> days;
  final DateTime? selectedDay;

  /// Indexes into [Activity.timeSlots] of the slots to show.
  final List<int> visibleSlots;
  final int? selectedSlot;
  final ValueChanged<DateTime> onSelectDay;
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
                  categoryLabel(activity),
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ),
            if (activity.rating != null)
              Text('★ ${activity.rating}', style: textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(
          activity.title,
          key: const Key('detailTitle'),
          style: activity.title.length > longTitleLength
              ? textTheme.headlineLarge
              : textTheme.displayMedium,
        ),
        if (_sourceAttribution(activity) case final attribution?) ...[
          const SizedBox(height: AppSpacing.x1),
          Text(attribution, key: const Key('sourceAttribution'), style: muted),
        ],
        const SizedBox(height: AppSpacing.x1),
        Text(
          [
            if (activity.neighbourhood.isNotEmpty) activity.neighbourhood,
            if (distanceFromCity case final city?)
              '${formatDistance(activity.distanceKm)} from the middle of $city'
            else
              '${formatDistance(activity.distanceKm)} away',
          ].join(' · '),
          style: muted,
        ),
        const SizedBox(height: AppSpacing.x4),
        note,
        const SizedBox(height: AppSpacing.x2),
        if (_hasFacts(activity)) ...[
          _FactsCard(activity: activity),
          const SizedBox(height: AppSpacing.x6),
        ],
        _HostRow(activity: activity),
        const SizedBox(height: AppSpacing.x6),
        if (activity.description.isNotEmpty) ...[
          Text("What you'll do", style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.x2),
          Text(activity.description, style: textTheme.bodyLarge),
        ],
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
        if (activity.kind == ActivityKind.place &&
            (activity.openingHours?.periods.isNotEmpty ?? false)) ...[
          const SizedBox(height: AppSpacing.x6),
          Text('Opening hours', style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.x2),
          for (var d = 1; d <= 7; d++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
              child: Row(
                children: [
                  SizedBox(
                    width: 56,
                    child: Text(_weekdayName(context, d), style: muted),
                  ),
                  Expanded(
                    child: Text(
                      formatDayHours(context, activity.openingHours!, d),
                      style: textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (activity.timeSlots.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x6),
          Text('Pick a time', style: textTheme.headlineMedium),
          if (days.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.x4),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: [
                for (final d in days)
                  _DateChip(
                    label: formatDate(context, d),
                    selected: d == selectedDay,
                    onTap: () => onSelectDay(d),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.x4),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - AppSpacing.x2) / 2;
              return Wrap(
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x2,
                children: [
                  for (final i in visibleSlots)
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

bool _hasFacts(Activity a) => switch (a.kind) {
  ActivityKind.event => a.startsAt != null || a.venue != null,
  ActivityKind.place => a.openingHours != null,
  ActivityKind.experience =>
    a.duration != null || a.groupSize != null || a.skillLevel != null,
};

String _weekdayName(BuildContext context, int weekday) {
  // 2024-01-01 was a Monday.
  final date = DateTime(2024, 1, weekday);
  return MaterialLocalizations.of(context)
      .formatMediumDate(date)
      .split(RegExp(r'[ ,]'))
      .first;
}

/// The distinct local dates among [slots], earliest first.
List<DateTime> slotDays(List<TimeSlot> slots) {
  final days = <DateTime>{
    for (final s in slots)
      if (s.startsAt != null)
        DateTime(
          s.startsAt!.toLocal().year,
          s.startsAt!.toLocal().month,
          s.startsAt!.toLocal().day,
        ),
  };
  return days.toList()..sort();
}

/// Indexes of the slots to show for [day]: those on it, and undated ones.
List<int> visibleSlotIndices(List<TimeSlot> slots, DateTime? day) => [
  for (var i = 0; i < slots.length; i++)
    if (day == null ||
        slots[i].startsAt == null ||
        DateUtils.isSameDay(slots[i].startsAt!.toLocal(), day))
      i,
];

/// The slot time in the device locale, or the provider's label when the slot
/// has no date. [withDate] adds the date of a dated slot.
String slotLabel(BuildContext context, TimeSlot slot, {bool withDate = false}) {
  final at = slot.startsAt;
  if (at == null) return slot.timeLabel;
  return withDate ? formatDateTime(context, at) : formatTime(context, at);
}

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
    final startsAt = activity.startsAt;
    final endsAt = activity.endsAt;
    final venue = activity.venue;
    final openStatus = formatOpenStatus(context, activity, DateTime.now());
    // A long venue name in a narrow column wraps into many short lines, so it
    // gets its own full-width row under the date and time.
    final venueOwnRow =
        activity.kind == ActivityKind.event &&
        startsAt != null &&
        venue != null &&
        venue.length > longVenueLength;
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
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (activity.kind == ActivityKind.event) ...[
                  if (startsAt != null) ...[
                    fact(
                      LucideIcons.calendar,
                      'Date',
                      formatDate(context, startsAt),
                    ),
                    fact(
                      LucideIcons.clock,
                      'Time',
                      endsAt == null
                          ? formatTime(context, startsAt)
                          : '${formatTime(context, startsAt)} - '
                                '${formatTime(context, endsAt)}',
                    ),
                  ],
                  if (venue != null && !venueOwnRow)
                    fact(LucideIcons.mapPin, 'Venue', venue),
                ] else if (activity.kind == ActivityKind.place) ...[
                  if (openStatus != null)
                    fact(LucideIcons.clock, 'Hours', openStatus),
                ] else ...[
                  if (duration != null)
                    fact(
                      LucideIcons.clock,
                      'Duration',
                      formatDuration(duration),
                    ),
                  if (groupSize != null)
                    fact(LucideIcons.users, 'Group size', '$groupSize max'),
                  if (skillLevel != null)
                    fact(
                      LucideIcons.chartNoAxesColumn,
                      'Skill level',
                      skillLevel,
                    ),
                ],
              ],
            ),
            if (venueOwnRow) ...[
              const SizedBox(height: AppSpacing.x4),
              Row(children: [fact(LucideIcons.mapPin, 'Venue', venue)]),
            ],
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
                  Text(
                    slotLabel(context, slot),
                    style: theme.textTheme.titleMedium,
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

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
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
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? scheme.primary : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadii.full),
              border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x4,
                  vertical: AppSpacing.x2,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                    ),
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
            vertical: AppSpacing.x2 + AppSpacing.x1,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.x2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (priceLine != null)
                    Text(
                      priceLine,
                      style: theme.textTheme.labelLarge?.copyWith(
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
              const SizedBox(height: AppSpacing.x2),
              FilledButton.icon(
                onPressed: onVisit,
                icon: const Icon(LucideIcons.externalLink, size: 18),
                label: Text(_ctaLabel(activity)),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
              ),
              if (_hasAffiliateDisclosure(activity)) ...[
                const SizedBox(height: AppSpacing.x1),
                Text(
                  'We may earn a commission when you book',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _hostLabel(Activity activity) => switch (activity.source) {
  'viator' => 'Viator',
  'ticketmaster' => 'Ticketmaster',
  'skiddle' => 'Skiddle',
  _ => activity.hostName,
};

String _ctaLabel(Activity activity) => switch (activity.source) {
  'viator' => 'Book on Viator',
  'ticketmaster' => 'Get tickets',
  'skiddle' => 'Get tickets',
  'geoapify' => 'Visit website',
  _ => 'Visit host site',
};

String? _sourceAttribution(Activity activity) => switch (activity.source) {
  'viator' => 'Listed on Viator',
  'ticketmaster' => 'Event from Ticketmaster',
  'skiddle' => 'Event from Skiddle',
  'geoapify' => 'Map data © OpenStreetMap contributors',
  _ => null,
};

bool _hasDestination(Activity activity) =>
    (activity.bookingUrl ?? '').isNotEmpty ||
    (activity.source == null && activity.hostUrl.isNotEmpty) ||
    (activity.source == 'sample' && activity.hostUrl.isNotEmpty);

String? _shareableLink(Activity activity) {
  for (final candidate in [activity.bookingUrl, activity.hostUrl]) {
    final value = candidate?.trim();
    if (value == null || value.isEmpty) continue;
    final uri = Uri.tryParse(value);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty) {
      return value;
    }
  }
  return null;
}

bool _hasAffiliateDisclosure(Activity activity) =>
    activity.source == 'viator' ||
    activity.source == 'ticketmaster' ||
    activity.source == 'skiddle';
