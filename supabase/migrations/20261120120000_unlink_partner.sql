-- ---------------------------------------------------------------------------
-- Partner de-link
-- ---------------------------------------------------------------------------
create or replace function public.unlink_partner()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_partner uuid;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select partner_id into v_partner
  from public.profiles
  where id = v_uid;

  if v_partner is null then
    return; -- not connected; nothing to do
  end if;

  update public.profiles set partner_id = null where id = v_uid;
  update public.profiles set partner_id = null where id = v_partner;
end;
$$;

revoke all on function public.unlink_partner() from public, anon;
grant execute on function public.unlink_partner() to authenticated;
