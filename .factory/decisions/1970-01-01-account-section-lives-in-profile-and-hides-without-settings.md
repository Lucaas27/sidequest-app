# Account section lives in Profile and hides without settings

Recorded 1970-01-01 by the software factory, job `0adce83b-6374-4736-aef9-79badca89628`.

## Context

Job 5 of the sign-in goal added the Account card and sign-in sheet.

## Decision

AppShell and ProfileScreen take an AuthService (default DisabledAuthService). AccountSection (lib/features/profile/presentation) renders nothing when isAvailable is false. AppShell calls restoreSession on start and on resume. Sign-in is a bottom sheet (sign_in_sheet.dart) with email, then a 6-digit code; Resend code shows after 60 seconds.

## Consequences

New screens that need the account take AuthService from AppShell, not from main directly. Error wording is in authErrorMessage. The golden is test/features/profile/goldens/account_section.png.
