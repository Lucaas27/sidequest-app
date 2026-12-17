# Feedback row is set by FEEDBACK_EMAIL and opens a mailto draft

Recorded 1970-01-01 by the software factory, job `02844c34-7f02-4fb5-b490-7e4863542496`.

## Context

Job 1 of Tester release notes and feedback route.

## Decision

AppConfig.feedbackUri returns a mailto Uri (subject and body prompts from lib/core/wording/feedback_wording.dart) only for a plain email address. FeedbackRow sits above PrivacyPolicyRow in Profile and opens it via HostSiteLauncher; AppShell takes feedbackUri.

## Consequences

The draft has no device, location or account details. New config keys go in the three config files and _keys. lib/ must not hold a dollar sign literal, so regex anchors with the dollar sign fail market_literals_test.
