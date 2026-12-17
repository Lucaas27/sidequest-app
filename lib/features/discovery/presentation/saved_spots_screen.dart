import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/wording/connection_wording.dart';
import '../../activities/domain/activity_repository.dart';
import '../application/saved_controller.dart';
import '../../profile/application/recently_viewed_controller.dart';
import '../../profile/presentation/sign_in_sheet.dart';
import 'activity_card.dart';
import 'discovery_destinations.dart';

/// Saved tab: the activities the user saved, or an empty state.
class SavedSpotsScreen extends StatelessWidget {
  const SavedSpotsScreen({
    required this.saved,
    this.repository,
    this.recent,
    this.onBrowse,
    this.authService = const DisabledAuthService(),
    this.syncs = false,
    super.key,
  });

  final SavedController saved;

  /// Lets the detail screen refresh a saved activity.
  final ActivityRepository? repository;
  final RecentlyViewedController? recent;

  /// Opens the Explore tab. When set, the empty state offers a button for it.
  final VoidCallback? onBrowse;

  /// Decides whether the empty state offers Sign in (available and signed out).
  final AuthService authService;

  /// True when this build sends saved spots to an account. Only then does
  /// the tab say that changes are waiting.
  final bool syncs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: saved,
      builder: (context, _) {
        final items = saved.saved;
        return ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.x6),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.x4,
                AppSpacing.pageMargin,
                AppSpacing.x4,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      'Saved spots',
                      style: theme.textTheme.displayMedium,
                    ),
                  ),
                  Text(
                    '${items.length} saved',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (syncs && saved.hasPending)
              StreamBuilder<AuthState>(
                stream: authService.authState,
                builder: (context, snapshot) {
                  if (snapshot.data is! SignedIn) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      0,
                      AppSpacing.pageMargin,
                      AppSpacing.x2,
                    ),
                    child: Text(
                      ConnectionWording.waitingToSync,
                      key: const Key('savedSyncWaiting'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            if (items.isEmpty)
              _EmptyState(onBrowse: onBrowse, authService: authService)
            else
              for (final a in items)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    0,
                    AppSpacing.pageMargin,
                    AppSpacing.cardGap,
                  ),
                  child: ActivityCard(
                    key: Key('saved-card-${a.id}'),
                    activity: a,
                    favourite: true,
                    onTap: () => openActivityDetail(
                      context,
                      a,
                      saved,
                      repository: repository,
                      recent: recent,
                    ),
                    onToggleFavourite: () => saved.remove(a.id),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.onBrowse, required this.authService});

  final VoidCallback? onBrowse;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.x6,
        AppSpacing.pageMargin,
        AppSpacing.x6,
      ),
      child: Column(
        children: [
          Icon(LucideIcons.heart, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'No saved spots yet',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            'Tap the heart on any activity to save it. '
            'Saved spots are kept on this phone.'
            '${authService.isAvailable ? ' If you sign in, they follow your account.' : ''}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (onBrowse != null) ...[
            const SizedBox(height: AppSpacing.x4),
            FilledButton(
              key: const Key('savedFindActivities'),
              onPressed: onBrowse,
              child: const Text('Find activities'),
            ),
          ],
          if (authService.isAvailable)
            StreamBuilder<AuthState>(
              stream: authService.authState,
              initialData: const SignedOut(),
              builder: (context, snapshot) {
                if (snapshot.data is! SignedOut) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.x4),
                  child: Column(
                    children: [
                      Text(
                        'Want your saved spots on every device?',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      TextButton(
                        key: const Key('savedSignIn'),
                        onPressed: () => showSignInSheet(context, authService),
                        child: const Text('Sign in'),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
