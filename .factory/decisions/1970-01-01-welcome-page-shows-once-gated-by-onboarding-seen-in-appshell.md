# Welcome page shows once, gated by onboarding.seen in AppShell

Recorded 1970-01-01 by the software factory, job `11b61d28-d32f-44dd-8718-266fd5a0b84b`.

## Context

Job 1 of First launch for new people added a welcome page before the location question.

## Decision

OnboardingController (lib/features/profile/application) keeps onboarding.seen with SharedPreferencesAsync. AppShell keeps the normal shell mounted but Offstage under the welcome, so the feed and location step start in their usual order; _prepareLocation waits until the flag is seen. clear() removes the key but leaves the open session running. test/flutter_test_config.dart seeds onboarding.seen = true; tests that reset storage to empty and build AppShell must use InMemorySharedPreferencesAsync.withData({'onboarding.seen': true}).

## Consequences

With the welcome up, the hidden feed's spinner stops pumpAndSettle: use pump with a duration there. phone_check.mjs sets flutter.onboarding.seen in localStorage for every screen except those marked fresh: true (welcome).
