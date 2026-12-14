import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import 'sign_in_sheet.dart';

/// Profile's Account card. Signed out it says so and offers sign-in;
/// signed in it shows the email and Sign out. Hidden entirely when the
/// build has no sign-in settings.
class AccountSection extends StatelessWidget {
  const AccountSection({required this.authService, super.key});

  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    if (!authService.isAvailable) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Account', style: text.titleLarge),
        const SizedBox(height: AppSpacing.x2),
        Material(
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: StreamBuilder<AuthState>(
              stream: authService.authState,
              initialData: const SignedOut(),
              builder: (context, snapshot) {
                final state = snapshot.data;
                if (state is SignedIn) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Signed in as', style: text.labelMedium),
                      const SizedBox(height: 2),
                      Text(state.email, style: text.titleMedium),
                      const SizedBox(height: AppSpacing.x4),
                      OutlinedButton(
                        onPressed: authService.signOut,
                        child: const Text('Sign out'),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Not signed in', style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'You can use Sidequest without an account.',
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x4),
                    FilledButton(
                      onPressed: () => showSignInSheet(context, authService),
                      child: const Text('Sign in or create account'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
