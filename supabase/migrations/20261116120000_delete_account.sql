-- ---------------------------------------------------------------------------
-- Account deletion
-- ---------------------------------------------------------------------------
-- Deletes the caller's auth.users row. Existing foreign keys cascade to
-- public.profiles, letters, user_devices and notification_events, so all
-- user-related database rows are removed. Avatar storage objects are cleaned
-- up by the client before this function is invoked, because storage objects
-- do not cascade with auth.users.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  delete from auth.users where id = v_uid;
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
