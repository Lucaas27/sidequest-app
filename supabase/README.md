# Database changes

Each change to the account database is one numbered SQL file in `supabase/migrations`, named `YYYYMMDDNNNNNN_name.sql`. Never edit a file after it has been applied. Add a new one.

## How to apply

1. Open the dev project in Supabase and go to the SQL editor.
2. Paste the files you have not applied yet, one at a time, in file name order, and run each.
3. Do not use a service-role key or any secret key for this. The SQL editor is enough, and no key is stored in this repository.

## Saved spots and preferences

`saved_spots` holds one row per person and spot. `user_preferences` holds one row per person. Row level security is on and forced for both, so a signed-in person can only read and change their own rows. Signed-out visitors have no access at all.

Every change carries a time (`changed_at`). Removing a spot keeps the row with `removed = true`, so an older copy cannot bring the spot back.

Two functions save changes: `apply_saved_change` and `apply_preferences`. They only write when the new change is newer than the stored one. If it is older or the same, the stored row stays as it is, and the function returns that stored row. They run with the caller's own rights, so the access rules apply to them too.

`backend/test/migrations.test.ts` checks every file: tables have row level security, rules check the signed-in person, nothing goes to signed-out visitors, and no service-role key or elevated function appears.
