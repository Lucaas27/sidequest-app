# Guest sign-in

The app uses Supabase Auth's anonymous sign-in. There is no sign-up screen. The
official `supabase_flutter` client restores its persisted session when the app
restarts. Sample builds work without Supabase settings and make no auth request.

## Local app configuration

Set `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` in the ignored
`config/staging.json` or `config/production.json` file. These are public app
settings; never put a secret or service-role key in a mobile build. Leave both
empty in `config/dev.json` for key-free sample builds and CI.

In the Supabase dashboard, enable **Authentication → Sign In / Providers →
Anonymous Sign-Ins** for the development project. Add the staging and production
project URL and publishable key only to their respective local config files.
Owner verification of real sign-in is required because this repository does
not contain a configured project.

## Worker token verification

Set `SUPABASE_URL` as a Worker variable for each environment. The Worker gets
the public signing keys from that project's `/auth/v1/.well-known/jwks.json`
endpoint. It accepts only asymmetric
ES256 or RS256 signatures, the project's `/auth/v1` issuer, `authenticated`
audience, and unexpired tokens containing a subject. Missing configuration,
unknown keys, and invalid tokens fail closed. No signing secret is stored in
the Worker or app.

## Abuse controls

Anonymous accounts can be created without a verified email, so they can be
abused to consume Auth and database resources. Before enabling this for public
use, the owner should enable Supabase's CAPTCHA protection for anonymous
sign-ins, choose a supported CAPTCHA provider and site key, and set reasonable
rate limits. Keep database row-level security enabled for every user table and
monitor Auth usage. The current Guest flow does not add a CAPTCHA widget; public
rollout requires an owner test of the configured protection and sign-in limits.
