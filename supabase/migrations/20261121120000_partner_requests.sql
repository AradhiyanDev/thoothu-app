-- ---------------------------------------------------------------------------
-- Partner requests (request / accept / reject) instead of instant linking
-- ---------------------------------------------------------------------------
create table if not exists public.partner_requests (
  id uuid primary key default gen_random_uuid(),
  from_user uuid not null references public.profiles (id) on delete cascade,
  to_user uuid not null references public.profiles (id) on delete cascade,
  invite_code_id uuid references public.invite_codes (id) on delete set null,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  constraint partner_requests_no_self check (from_user <> to_user)
);

create index if not exists partner_requests_to_user_idx
  on public.partner_requests (to_user, status);
create index if not exists partner_requests_from_user_idx
  on public.partner_requests (from_user, status);

alter table public.partner_requests enable row level security;

drop policy if exists "users read own partner requests" on public.partner_requests;
create policy "users read own partner requests"
  on public.partner_requests for select
  to authenticated
  using (from_user = auth.uid() or to_user = auth.uid());

revoke all on public.partner_requests from anon, authenticated;
grant select on public.partner_requests to authenticated;

-- ---------------------------------------------------------------------------
-- RPC: look up the creator's profile from an invite code (verification)
-- ---------------------------------------------------------------------------
create or replace function public.get_invite_creator_profile(p_code text)
returns table (id uuid, username text, full_name text, avatar_url text)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_code public.invite_codes%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select * into v_code
  from public.invite_codes
  where code = upper(trim(p_code))
    and status = 'active';

  if not found or v_code.expires_at < now() then
    raise exception 'This invite code is invalid or has expired'
      using errcode = 'P0002';
  end if;

  if v_code.creator_id = v_uid then
    raise exception 'You cannot use your own invite code' using errcode = '22023';
  end if;

  return query
  select p.id, p.username, p.full_name, p.avatar_url
  from public.profiles p
  where p.id = v_code.creator_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: send a partner request using an invite code (no instant linking)
-- ---------------------------------------------------------------------------
create or replace function public.send_partner_request(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_code public.invite_codes%rowtype;
  v_request_id uuid;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select * into v_code
  from public.invite_codes
  where code = upper(trim(p_code))
    and status = 'active';

  if not found or v_code.expires_at < now() then
    raise exception 'This invite code is invalid or has expired'
      using errcode = 'P0002';
  end if;

  if v_code.creator_id = v_uid then
    raise exception 'You cannot use your own invite code' using errcode = '22023';
  end if;

  if exists (
    select 1 from public.profiles
    where id in (v_uid, v_code.creator_id) and partner_id is not null
  ) then
    raise exception 'One of you is already connected to a partner'
      using errcode = '23505';
  end if;

  -- Avoid duplicate pending requests between the same pair.
  if exists (
    select 1 from public.partner_requests
    where status = 'pending'
      and ((from_user = v_uid and to_user = v_code.creator_id)
           or (from_user = v_code.creator_id and to_user = v_uid))
  ) then
    raise exception 'A partner request is already pending' using errcode = '23505';
  end if;

  insert into public.partner_requests (from_user, to_user, invite_code_id)
  values (v_uid, v_code.creator_id, v_code.id)
  returning id into v_request_id;

  return v_request_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: list pending requests received by the current user
-- ---------------------------------------------------------------------------
create or replace function public.get_pending_partner_requests()
returns table (
  request_id uuid,
  from_user_id uuid,
  username text,
  full_name text,
  avatar_url text,
  created_at timestamptz
)
language sql
security definer
set search_path = public
as $$
  select pr.id, pr.from_user, p.username, p.full_name, p.avatar_url, pr.created_at
  from public.partner_requests pr
  join public.profiles p on p.id = pr.from_user
  where pr.to_user = auth.uid() and pr.status = 'pending'
  order by pr.created_at desc;
$$;

-- ---------------------------------------------------------------------------
-- RPC: accept or reject a partner request
-- ---------------------------------------------------------------------------
create or replace function public.respond_partner_request(
  p_request_id uuid,
  p_accept boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.partner_requests%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select * into v_req
  from public.partner_requests
  where id = p_request_id and to_user = v_uid and status = 'pending';

  if not found then
    raise exception 'This request is no longer pending' using errcode = 'P0002';
  end if;

  if p_accept then
    if exists (
      select 1 from public.profiles
      where id in (v_uid, v_req.from_user) and partner_id is not null
    ) then
      raise exception 'One of you is already connected to a partner'
        using errcode = '23505';
    end if;

    update public.profiles set partner_id = v_req.from_user where id = v_uid;
    update public.profiles set partner_id = v_uid where id = v_req.from_user;
  end if;

  update public.partner_requests
  set status = case when p_accept then 'accepted' else 'rejected' end,
      responded_at = now()
  where id = p_request_id;
end;
$$;

-- Keep redeem_invite_code for backwards compat but now it just validates;
-- actual linking happens via send_partner_request + respond.
-- (redeem_invite_code is replaced to delegate to send_partner_request)
create or replace function public.redeem_invite_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
begin
  return public.send_partner_request(p_code);
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
revoke all on function public.get_invite_creator_profile(text) from public, anon;
revoke all on function public.send_partner_request(text) from public, anon;
revoke all on function public.get_pending_partner_requests() from public, anon;
revoke all on function public.respond_partner_request(uuid, boolean) from public, anon;

grant execute on function public.get_invite_creator_profile(text) to authenticated;
grant execute on function public.send_partner_request(text) to authenticated;
grant execute on function public.get_pending_partner_requests() to authenticated;
grant execute on function public.respond_partner_request(uuid, boolean) to authenticated;
