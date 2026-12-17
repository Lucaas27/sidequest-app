# Owner launch checklist

This page lists every step only the owner can do before the first testers, in the order to do them. For each step it says where to do it, how to tell it worked, and what stays broken until it is done.

It links to the detailed guides and does not repeat them. Open the guide for the how.

**Nothing on this page was run against a real project or phone.** The steps come from the guides, not from a live check. Never paste a key, token or email address into an issue or chat. When you report a result, write only what it printed, such as a status code.

## Summary

| # | Step | Time guess | What stays broken until done |
|---|---|---|---|
| 1 | Supabase project, email code templates, signing keys | 30 min | No sign-in |
| 2 | Run the two SQL files | 10 min | No saved-spot sync, no Delete my data on an account |
| 3 | Set the four Supabase variables and build values, deploy Worker then app | 20 min | Sign-in and sync stay hidden or answer "not configured" |
| 4 | Provider keys and the health check | 1 hour | Missing providers show no activities |
| 5 | Fill the OWNER lines in the privacy policy, copy to the page, record the ICO fee answer | 30 min | The policy cannot be published |
| 6 | Choose and deploy the privacy page address, set the app setting | 20 min | No public policy address, no Profile link |
| 7 | Enter the App Store privacy answers and policy address | 30 min | No App Store submission |
| 8 | Phone checks on the iPhone | 30 min | Nobody has seen sign-in, sync and deletion work for real |
| 9 | Choose the feedback address, set it in the config files, send testers the guide | 10 min | No Feedback row in Profile, testers have no guide |

## 1. Supabase project, email code templates, signing keys

- **Where:** the Supabase dashboard. Follow steps 1 to 7 of [`SUPABASE.md`](SUPABASE.md).
- **Worked when:** the check in step 7 of that guide prints `HTTP status: 200` and at least one public key. Email sign-in is on, anonymous sign-ins are off, and the email templates show the 6-digit code.
- **Until then:** nobody can sign in. Browsing and local saving still work.

## 2. Run the two SQL files

- **Where:** the Supabase dashboard, SQL Editor. Run each file in `supabase/migrations/` once, oldest name first: `20261217000001_saved_spots_and_preferences.sql`, then `20261217000002_delete_my_account.sql`. If a new file is added later, run only the new one. See "Turn on sync", step 1, in [`SUPABASE.md`](SUPABASE.md#turn-on-sync).
- **Worked when:** the Table Editor shows **RLS enabled** on both `saved_spots` and `user_preferences`.
- **Until then:** saved spots and preferences stay on the phone only, and Delete my data cannot remove an account.

## 3. Set the four Supabase variables and build values, deploy Worker before app

- **Where:** GitHub repository settings, Actions variables, then your ignored `config/staging.json` and `config/production.json`. See "Turn on sync", steps 3 to 5, in [`SUPABASE.md`](SUPABASE.md#turn-on-sync). The four variables are `SUPABASE_URL_STAGING`, `SUPABASE_URL_PRODUCTION`, `SUPABASE_PUBLISHABLE_KEY_STAGING` and `SUPABASE_PUBLISHABLE_KEY_PRODUCTION`. The build values in the config files are `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. [`RELEASE.md`](../RELEASE.md) lists the build values.
- **Worked when:** the Worker is deployed first and the manual sign-in check in [`SUPABASE.md`](SUPABASE.md#manual-sign-in-check) prints `HTTP status: 200`. Only then install the new app.
- **Until then:** the Worker answers `503 sync_not_configured`, and the app hides sign-in or stays local.

## 4. Provider keys and the health check

- **Where:** the Viator, Ticketmaster, Skiddle and Geoapify sites, then the Worker secrets. Follow [`PROVIDERS.md`](PROVIDERS.md).
- **Worked when:** `/v1/health` on the Worker lists all four providers as `ok`, not `off`.
- **Until then:** each provider without a key shows `off` and adds no activities.

## 5. Fill the OWNER lines in the privacy policy

- **Where:** [`docs/PRIVACY.md`](../PRIVACY.md), then the same change in `site/privacy/index.html`. Fill your name and contact, the Supabase region, the Cloudflare transfer safeguard and log days. Do the ICO self-assessment and write down whether you pay the fee or are exempt. The list is in [`APP_STORE_PRIVACY.md`](../APP_STORE_PRIVACY.md#things-only-the-owner-can-do).
- **Worked when:** no line in the policy still says OWNER, the page matches the policy, and `bash backend/checks.sh` passes.
- **Until then:** the policy says not to publish it.

## 6. Choose and deploy the privacy page address

- **Where:** Cloudflare, then `config/staging.json` and `config/production.json`. Follow [`PRIVACY_PAGE.md`](PRIVACY_PAGE.md). Set `PRIVACY_POLICY_URL` to the address, starting with `https://`.
- **Worked when:** the address opens in a private window with no sign-in, and the Profile screen shows a Privacy policy row after a rebuild.
- **Until then:** there is no public policy to give the App Store, and Profile hides the link.

## 7. Enter the App Store privacy answers and policy address

- **Where:** App Store Connect, App Privacy and App Information. Copy the answers from [`APP_STORE_PRIVACY.md`](../APP_STORE_PRIVACY.md), and paste the address from step 6.
- **Worked when:** App Store Connect shows the privacy answers as complete and the policy address as saved.
- **Until then:** the app cannot be submitted for review.

## 8. Phone checks on the iPhone

- **Where:** your iPhone, with a build from [`RELEASE.md`](../RELEASE.md) and the manual check in [`SUPABASE.md`](SUPABASE.md#manual-sign-in-check). Do each of these:
  - Sign in with a real email code.
  - Save a spot, sign out, sign in again, and see the spot is still there.
  - Use Delete my data on a test account.
  - Tap the Profile privacy policy link and see the page open.
- **Worked when:** all four work. Write down only "worked" or "failed" for each, with no email or token.
- **Until then:** the app has not been seen working with a real account on a real phone.

## 9. Choose the feedback address and send testers the guide

- **Where:** pick an email address you will read, then set `FEEDBACK_EMAIL` to it in `config/staging.json` and `config/production.json` (the `.example` files show the line). [`RELEASE.md`](../RELEASE.md) lists the build values. Rebuild the app. Then send each tester [`TESTER_GUIDE.md`](../TESTER_GUIDE.md).
- **Worked when:** after a rebuild, Profile shows a Feedback row, and tapping it opens a mail draft addressed to you. The draft holds no device, location or account details.
- **Until then:** Profile hides the Feedback row. Testers have no way to send feedback from the app.

## Left for later, owner decisions

These are not needed for the first testers. Each needs your decision first.

- **Crash reporting.** [`CRASH_REPORTING.md`](../proposals/CRASH_REPORTING.md). Until you choose, nobody learns of a crash unless a tester tells you.
- **Weekend alerts.** [`WEEKEND_ALERTS_PUSH.md`](../proposals/WEEKEND_ALERTS_PUSH.md). Until you choose and have a paid Apple team, there are no alerts and the toggle stays hidden.
- **Signing and installing on the Mac.** [`RELEASE.md`](../RELEASE.md). CI builds only check that the app compiles. Until you sign and install it yourself, no testers get a build.
