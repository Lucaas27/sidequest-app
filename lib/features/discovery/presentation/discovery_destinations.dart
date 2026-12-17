import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../activities/domain/activity.dart';
import '../../location/location_controller.dart';
import '../../activities/domain/activity_repository.dart';
import '../application/filter_controller.dart';
import '../../map/presentation/map_explorer_screen.dart';
import '../application/saved_controller.dart';
import '../../profile/application/recently_viewed_controller.dart';
import 'activity_detail_screen.dart';
import 'mood_quiz_screen.dart';

// Each destination is pushed from one function, so a screen can be replaced
// in a single place.

void openActivityDetail(
  BuildContext context,
  Activity activity,
  SavedController saved, {
  ActivityRepository? repository,
  RecentlyViewedController? recent,
  String? distanceFromCity,
}) {
  recent?.record(activity);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ActivityDetailScreen(
        activity: activity,
        saved: saved,
        repository: repository,
        distanceFromCity: distanceFromCity,
      ),
    ),
  );
}

void openMoodQuiz(
  BuildContext context,
  FilterController filters,
  ActivityRepository repository,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MoodQuizScreen(filters: filters, repository: repository),
    ),
  );
}

void openMap(
  BuildContext context,
  FilterController filters,
  ActivityRepository repository,
  SavedController saved, {
  RecentlyViewedController? recent,
  LocationController? location,
  String? searchText,
  String? category,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MapExplorerScreen(
        repository: repository,
        filters: filters,
        saved: saved,
        recent: recent,
        location: location,
        searchText: searchText,
        category: category,
      ),
    ),
  );
}

/// A titled blank screen with a back button. No screen uses it today; tests
/// check that none is shown.
class DestinationPlaceholder extends StatelessWidget {
  const DestinationPlaceholder({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                container: true,
                button: true,
                label: 'Back',
                child: InkResponse(
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: ExcludeSemantics(
                      child: Icon(LucideIcons.arrowLeft, size: 24),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
            ],
          ),
        ),
      ),
    );
  }
}
