-- Saved spots and preferences, one set of rows per signed-in person.
-- Apply once, in the SQL editor of the dev project. Never edit after applying;
-- add a new numbered file instead.

create table public.saved_spots (
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  activity_id text not null check (char_length(activity_id) between 1 and 200),
  snapshot jsonb,
  -- A removed row is a tombstone: it keeps changed_at so an older copy cannot bring the spot back.
  removed boolean not null default false,
  changed_at timestamptz not null,
  primary key (user_id, activity_id)
);

create table public.user_preferences (
  user_id uuid primary key default auth.uid() references auth.users on delete cascade,
  data jsonb not null,
  changed_at timestamptz not null
);

alter table public.saved_spots enable row level security;
alter table public.saved_spots force row level security;
alter table public.user_preferences enable row level security;
alter table public.user_preferences force row level security;

revoke all on public.saved_spots from anon;
revoke all on public.user_preferences from anon;
revoke all on public.saved_spots from authenticated;
revoke all on public.user_preferences from authenticated;
grant select, insert, update, delete on public.saved_spots to authenticated;
grant select, insert, update, delete on public.user_preferences to authenticated;

create policy saved_spots_select on public.saved_spots
  for select to authenticated using (user_id = (select auth.uid()));
create policy saved_spots_insert on public.saved_spots
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy saved_spots_update on public.saved_spots
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy saved_spots_delete on public.saved_spots
  for delete to authenticated using (user_id = (select auth.uid()));

create policy user_preferences_select on public.user_preferences
  for select to authenticated using (user_id = (select auth.uid()));
create policy user_preferences_insert on public.user_preferences
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy user_preferences_update on public.user_preferences
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy user_preferences_delete on public.user_preferences
  for delete to authenticated using (user_id = (select auth.uid()));

-- Newer change wins. An older or equal change leaves the stored row as it is,
-- and the stored row is returned so the caller can see what is kept.
create function public.apply_saved_change(
  p_activity_id text, p_snapshot jsonb, p_removed boolean, p_changed_at timestamptz
) returns public.saved_spots
language plpgsql
security invoker
set search_path = ''
as $$
declare
  result public.saved_spots;
begin
  insert into public.saved_spots as s (user_id, activity_id, snapshot, removed, changed_at)
  values ((select auth.uid()), p_activity_id, p_snapshot, p_removed, p_changed_at)
  on conflict (user_id, activity_id) do update
    set snapshot = excluded.snapshot,
        removed = excluded.removed,
        changed_at = excluded.changed_at
    where excluded.changed_at > s.changed_at;

  select * into result from public.saved_spots
  where user_id = (select auth.uid()) and activity_id = p_activity_id;
  return result;
end;
$$;

create function public.apply_preferences(p_data jsonb, p_changed_at timestamptz)
returns public.user_preferences
language plpgsql
security invoker
set search_path = ''
as $$
declare
  result public.user_preferences;
begin
  insert into public.user_preferences as p (user_id, data, changed_at)
  values ((select auth.uid()), p_data, p_changed_at)
  on conflict (user_id) do update
    set data = excluded.data,
        changed_at = excluded.changed_at
    where excluded.changed_at > p.changed_at;

  select * into result from public.user_preferences
  where user_id = (select auth.uid());
  return result;
end;
$$;

revoke all on function public.apply_saved_change(text, jsonb, boolean, timestamptz) from public, anon;
revoke all on function public.apply_preferences(jsonb, timestamptz) from public, anon;
grant execute on function public.apply_saved_change(text, jsonb, boolean, timestamptz) to authenticated;
grant execute on function public.apply_preferences(jsonb, timestamptz) to authenticated;
