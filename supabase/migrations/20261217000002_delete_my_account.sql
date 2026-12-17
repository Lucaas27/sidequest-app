-- Lets a signed-in person delete their own saved spots, preferences and
-- sign-in identity, and nobody else's. Run once in the SQL editor.
--
-- This is the only function in the project that runs with its owner's rights.
-- It takes no parameters, so the caller cannot name another account: every
-- delete is limited to the row whose owner is auth.uid().

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  delete from public.saved_spots where user_id = auth.uid();
  delete from public.user_preferences where user_id = auth.uid();
  delete from auth.users where id = auth.uid();
end;
$$;

revoke execute on function public.delete_my_account() from public;
revoke execute on function public.delete_my_account() from anon;
grant execute on function public.delete_my_account() to authenticated;
