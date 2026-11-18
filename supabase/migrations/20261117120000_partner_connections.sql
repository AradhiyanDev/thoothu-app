-- ---------------------------------------------------------------------------
-- Partner connections and invite codes
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column if not exists partner_id uuid references public.profiles (id) on delete set null;

create index if not exists profiles_partner_idx
  on public.profiles (partner_id);

create table if not exists public.invite_codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  creator_id uuid not null references public.profiles (id) on delete cascade,
  expires_at timestamptz not null,
  used_by uuid references public.profiles (id) on delete set null,
  used_at timestamptz,
  status text not null default 'active'
    check (status in ('active', 'used', 'expired', 'revoked')),
  created_at timestamptz not null default now()
);

create index if not exists invite_codes_creator_idx
  on public.invite_codes (creator_id);
create index if not exists invite_codes_code_idx
  on public.invite_codes (code);

alter table public.invite_codes enable row level security;

drop policy if exists "creators read own invite codes" on public.invite_codes;
create policy "creators read own invite codes"
  on public.invite_codes for select
  to authenticated
  using (creator_id = auth.uid());

revoke all on public.invite_codes from anon, authenticated;
grant select on public.invite_codes to authenticated;

-- ---------------------------------------------------------------------------
-- RPC: create an invite code for the current user
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- RPC: redeem an invite code and connect both users
-- ---------------------------------------------------------------------------
create or replace function public.redeem_invite_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_invite public.invite_codes%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select * into v_invite
  from public.invite_codes
  where code = upper(trim(p_code))
    and status = 'active';

  if not found then
    raise exception 'This invite code is invalid or has expired'
      using errcode = 'P0002';
  end if;

  if v_invite.expires_at < now() then
    update public.invite_codes set status = 'expired' where id = v_invite.id;
    raise exception 'This invite code has expired' using errcode = 'P0002';
  end if;

  if v_invite.creator_id = v_uid then
    raise exception 'You cannot use your own invite code' using errcode = '22023';
  end if;

  if exists (
    select 1 from public.profiles
    where id in (v_uid, v_invite.creator_id) and partner_id is not null
  ) then
    raise exception 'One of you is already connected to a partner'
      using errcode = '23505';
  end if;

  update public.profiles set partner_id = v_invite.creator_id where id = v_uid;
  update public.profiles set partner_id = v_uid where id = v_invite.creator_id;

  update public.invite_codes
  set status = 'used', used_by = v_uid, used_at = now()
  where id = v_invite.id;

  return v_invite.creator_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: fetch the current user's partner profile
-- ---------------------------------------------------------------------------
create or replace function public.get_my_partner()
returns table (id uuid, username text, full_name text, avatar_url text)
language sql
security definer
set search_path = public
as $$
  select p.id, p.username, p.full_name, p.avatar_url
  from public.profiles p
  where p.id = (select partner_id from public.profiles where id = auth.uid());
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
revoke all on function public.create_invite_code() from public, anon;
revoke all on function public.redeem_invite_code(text) from public, anon;
revoke all on function public.get_my_partner() from public, anon;

grant execute on function public.create_invite_code() to authenticated;
grant execute on function public.redeem_invite_code(text) to authenticated;
grant execute on function public.get_my_partner() to authenticated;
