# Decision (2026-12-17): Location explanation shows once, gated by onboarding.locationExplained

Recorded 1970-01-01 by the software factory, job `8f31c1b2-c11b-4d32-b98b-b2051e4658c8`.

## Context

Job 2 of First launch for new people: the explanation must show in every build before any system prompt.

## Decision

lib/features/location/presentation/location_explanation.dart holds the one explanation dialog (showLocationExplanation, two equal buttons Use my location and Choose a city, not dismissible) and showCityPicker. OnboardingController keeps onboarding.locationExplained. AppShell._prepareLocation shows the dialog when location is on and the flag is unset, whatever showLocationRationale says. The Profile toggle shows the same dialog only when showLocationRationale is true. The words say the rounded position goes to our server and the listing providers and is not saved to an account, matching PRIVACY.md.

## Consequences

test/flutter_test_config.dart and tests that reset storage must seed onboarding.locationExplained: true next to onboarding.seen. delete_my_data_test.dart lists the key. phone_check.mjs has location and city screens; other screens still tap Choose a city then London.
