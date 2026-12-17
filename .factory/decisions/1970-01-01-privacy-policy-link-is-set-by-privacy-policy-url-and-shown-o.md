# Privacy policy link is set by PRIVACY_POLICY_URL and shown only for https

Recorded 1970-01-01 by the software factory, job `5ec9d09f-1050-4d46-8a9a-74c19bfa5239`.

## Context

Job 6 of the privacy goal added the Profile link.

## Decision

AppConfig.privacyPolicyUri returns the address only when it is plain https (no user info); AppShell and ProfileScreen take privacyPolicyUri and a HostSiteLauncher; PrivacyPolicyRow is hidden when null. phone_check.mjs takes --privacy-url to build with the setting.

## Consequences

New config keys must be added to the three config files and to _keys in test/config/release_config_test.dart. The owner sets the value in staging.json and production.json.
