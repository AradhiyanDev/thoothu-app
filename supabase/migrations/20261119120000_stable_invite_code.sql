-- One stable invite code per user: reuse an active, non-expired code instead
-- of minting a new one on every call.
create or replace function public.create_invite_code()
returns text
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_uid uuid := auth.uid();
  v_code text;
  v_existing text;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  if exists (
    select 1 from public.profiles where id = v_uid and partner_id is not null
  ) then
    raise exception 'You are already connected to a partner' using errcode = '23505';
  end if;

  -- Reuse an existing active, non-expired code.
  select code into v_existing
  from public.invite_codes
  where creator_id = v_uid
    and status = 'active'
    and expires_at > now()
  order by created_at desc
  limit 1;

  if v_existing is not null then
    return v_existing;
  end if;

  -- Revoke/mark expired any stale codes.
  update public.invite_codes
  set status = 'expired'
  where creator_id = v_uid
    and status = 'active'
    and expires_at <= now();

  update public.invite_codes
  set status = 'revoked'
  where creator_id = v_uid
    and status = 'active';

  v_code := 'THU-' || upper(substr(encode(gen_random_bytes(4), 'hex'), 1, 6));

  insert into public.invite_codes (code, creator_id, expires_at)
  values (v_code, v_uid, now() + interval '365 days');

  return v_code;
end;
$$;

revoke all on function public.create_invite_code() from public, anon;
grant execute on function public.create_invite_code() to authenticated;
