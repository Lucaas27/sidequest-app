import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import 'loop_mark.dart';

/// Shown once, on the first launch, before the location question.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({required this.onContinue, super.key});

  final VoidCallback onContinue;

  static const List<(IconData, String)> _lines = [
    (Icons.near_me_outlined, 'Find things to do near you'),
    (Icons.tune, 'Filter by time, budget and mood'),
    (Icons.open_in_new, "Book on the host's own site"),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      key: const Key('welcomeScreen'),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: box.maxHeight - 2 * AppSpacing.pageMargin,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LoopMark(size: 56),
                  const SizedBox(height: AppSpacing.x4),
                  Semantics(
                    header: true,
                    child: Text(
                      'Welcome to Sidequest',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x6),
                  for (final (icon, text) in _lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.x4),
                      child: Row(
                        children: [
                          Icon(icon, color: scheme.primary),
                          const SizedBox(width: AppSpacing.x4),
                          Expanded(
                            child: Text(text, style: theme.textTheme.bodyLarge),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.x4),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('welcomeContinue'),
                      onPressed: onContinue,
                      child: const Text('Get started'),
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
