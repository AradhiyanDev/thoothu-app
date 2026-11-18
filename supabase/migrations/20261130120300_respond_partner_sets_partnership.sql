-- ---------------------------------------------------------------------------
-- Fix: respond_partner_request must set partnership_id on both profiles.
--
-- Previously only partner_id was set, so couples connecting via the partner
-- request flow ended up with NULL partnership_id. That caused the
-- partner-scoped "letters readable by participants" RLS policy to hide every
-- letter they wrote (including right after sending), surfacing as
-- "Letter <id> not found after send." and "Connect with your partner before
-- writing" even though they were connected.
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
  v_partnership_id uuid := gen_random_uuid();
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

    update public.profiles
    set partner_id = v_req.from_user,
        partnership_id = v_partnership_id
    where id = v_uid;

    update public.profiles
    set partner_id = v_uid,
        partnership_id = v_partnership_id
    where id = v_req.from_user;
  end if;

  update public.partner_requests
  set status = case when p_accept then 'accepted' else 'rejected' end,
      responded_at = now()
  where id = p_request_id;
end;
$$;

revoke all on function public.respond_partner_request(uuid, boolean) from public, anon;
grant execute on function public.respond_partner_request(uuid, boolean) to authenticated;
