-- ---------------------------------------------------------------------------
-- Partner-scoped letters
--
-- A letter belongs to the partnership that existed when it was written. When
-- two people disconnect, their partnership id is cleared, so every letter
-- (including drafts and archives) stops being visible to both of them. A later
-- reconnection creates a fresh partnership id, so the old letters never come
-- back and the new relationship starts with an empty mailbox.
-- ---------------------------------------------------------------------------

alter table public.profiles
  add column if not exists partnership_id uuid;

alter table public.letters
  add column if not exists partnership_id uuid;

create index if not exists profiles_partnership_idx
  on public.profiles (partnership_id);
create index if not exists letters_partnership_idx
  on public.letters (partnership_id);

-- Backfill currently connected couples with one shared partnership id each.
with connected as (
  select id, partner_id
  from public.profiles
  where partner_id is not null
),
pairs as (
  select connected.id as user_id,
         connected.partner_id,
         gen_random_uuid() as partnership_id
  from connected
  where connected.id < connected.partner_id
)
update public.profiles p
set partnership_id = pairs.partnership_id
from pairs
where p.id = pairs.user_id or p.id = pairs.partner_id;

-- Backfill letters created under the current partnership.
update public.letters l
set partnership_id = p.partnership_id
from public.profiles p
where l.sender_id = p.id
  and l.partnership_id is null
  and p.partnership_id is not null;

-- ---------------------------------------------------------------------------
-- Connect / disconnect manage the partnership id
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
  v_partnership_id uuid := gen_random_uuid();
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

  update public.profiles
  set partner_id = v_invite.creator_id,
      partnership_id = v_partnership_id
  where id = v_uid;

  update public.profiles
  set partner_id = v_uid,
      partnership_id = v_partnership_id
  where id = v_invite.creator_id;

  update public.invite_codes
  set status = 'used', used_by = v_uid, used_at = now()
  where id = v_invite.id;

  return v_invite.creator_id;
end;
$$;

create or replace function public.unlink_partner()
returns void
language plpgsql
security definer
set search_path = public, private, extensions
as $$
declare
  v_uid uuid := auth.uid();
  v_partner uuid;
  v_url text;
  v_secret text;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select partner_id into v_partner
  from public.profiles
  where id = v_uid;

  if v_partner is null then
    return;
  end if;

  -- Clearing partnership_id hides every letter from both sides. The letters
  -- themselves are kept for audit, but they no longer belong to an active
  -- partnership, so a future reconnection starts with an empty mailbox.
  update public.profiles
  set partner_id = null,
      partnership_id = null
  where id in (v_uid, v_partner);

  begin
    select decrypted_secret into v_url
    from vault.decrypted_secrets
    where name = 'thoothu_send_partner_url'
    limit 1;

    select decrypted_secret into v_secret
    from vault.decrypted_secrets
    where name = 'thoothu_webhook_secret'
    limit 1;

    if v_url is not null and v_url <> '' and v_secret is not null and v_secret <> '' then
      perform net.http_post(
        url := v_url,
        body := jsonb_build_object(
          'recipient_id', v_partner,
          'title', 'Partner disconnected',
          'body', 'Your partner has disconnected from you on Thoodhu.'
        ),
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-webhook-secret', v_secret
        ),
        timeout_milliseconds := 5000
      );
    end if;
  exception when others then
    null;
  end;
end;
$$;

-- ---------------------------------------------------------------------------
-- New letters inherit the sender's current partnership
-- ---------------------------------------------------------------------------
create or replace function private.prepare_letter()
returns trigger
language plpgsql
security definer
set search_path = public, private
as $$
declare
  v_uid uuid := auth.uid();
  v_target public.letters%rowtype;
  v_root public.letters%rowtype;
  v_last public.letters%rowtype;
  v_root_id uuid;
  v_partner uuid;
  v_partnership_id uuid;
begin
  new.title := btrim(coalesce(new.title, ''));
  new.content := btrim(coalesce(new.content, ''));
  new.theme_id := coalesce(nullif(btrim(new.theme_id), ''), 'classic');
  new.template_id := nullif(btrim(coalesce(new.template_id, '')), '');
  new.client_token := coalesce(new.client_token, gen_random_uuid());

  if new.recipient_id = new.sender_id then
    raise exception 'You cannot send a letter to yourself'
      using errcode = '23514';
  end if;

  if v_uid is not null and new.sender_id is distinct from v_uid then
    raise exception 'Sender identity must match the signed-in user'
      using errcode = '42501';
  end if;

  if new.status is null or new.status = 'sent' then
    new.status := 'delivered';
  end if;

  if new.status not in ('draft', 'delivered') then
    raise exception 'A letter cannot be created in the % state', new.status
      using errcode = '22023';
  end if;

  new.created_at := clock_timestamp();
  new.updated_at := clock_timestamp();
  new.is_read := false;
  new.read_at := null;
  new.opened_at := null;
  new.sender_archived_at := null;
  new.recipient_archived_at := null;

  if new.status = 'draft' then
    new.sent_at := null;
    new.delivered_at := null;

    if new.reply_to_id is not null then
      raise exception 'Drafts cannot be replies'
        using errcode = '22023';
    end if;
  else
    new.sent_at := clock_timestamp();
    new.delivered_at := new.sent_at;

    if char_length(new.title) = 0 or char_length(new.content) = 0 then
      raise exception 'Add a title and a message before sending'
        using errcode = '22023';
    end if;
  end if;

  if new.reply_to_id is not null then
    select * into v_target
    from public.letters
    where id = new.reply_to_id;

    if not found then
      raise exception 'The letter being replied to does not exist'
        using errcode = 'P0002';
    end if;

    if v_target.status = 'draft' then
      raise exception 'You cannot reply to a draft'
        using errcode = 'P0002';
    end if;

    v_root_id := coalesce(v_target.reply_to_id, v_target.id);
    select * into v_root
    from public.letters
    where id = v_root_id;

    if not found then
      raise exception 'The conversation could not be found'
        using errcode = 'P0002';
    end if;

    if new.sender_id is distinct from v_root.sender_id
       and new.sender_id is distinct from v_root.recipient_id then
      raise exception 'You are not part of this conversation'
        using errcode = '42501';
    end if;

    if new.recipient_id is distinct from v_root.sender_id
       and new.recipient_id is distinct from v_root.recipient_id then
      raise exception 'You cannot reply to this conversation'
        using errcode = '42501';
    end if;

    perform pg_advisory_xact_lock(hashtextextended(v_root_id::text, 0));

    select * into v_last
    from public.letters
    where (id = v_root_id or reply_to_id = v_root_id)
      and status <> 'draft'
    order by created_at desc, id desc
    limit 1;

    if new.sender_id is distinct from v_last.recipient_id
       or new.recipient_id is distinct from v_last.sender_id then
      raise exception 'This reply is not addressed to the other person in the conversation'
        using errcode = '42501';
    end if;

    new.reply_to_id := v_root_id;
    new.status := 'delivered';
  end if;

  if v_uid is not null then
    select partner_id, partnership_id
      into v_partner, v_partnership_id
    from public.profiles
    where id = new.sender_id;

    if v_partner is null then
      raise exception 'Connect with your partner before writing letters'
        using errcode = 'P0002';
    end if;

    if v_partner is distinct from new.recipient_id then
      raise exception 'You can only exchange letters with your connected partner'
        using errcode = '42501';
    end if;
  else
    select partnership_id into v_partnership_id
    from public.profiles
    where id = new.sender_id;
  end if;

  new.partnership_id := coalesce(new.partnership_id, v_partnership_id);

  return new;
end;
$$;

drop trigger if exists letters_prepare_before_insert on public.letters;
create trigger letters_prepare_before_insert
  before insert on public.letters
  for each row execute function private.prepare_letter();

-- ---------------------------------------------------------------------------
-- RLS: only letters of the active partnership are visible
-- ---------------------------------------------------------------------------
drop policy if exists "letters readable by participants" on public.letters;
create policy "letters readable by participants"
  on public.letters for select
  to authenticated
  using (
    (sender_id = auth.uid() or recipient_id = auth.uid())
    and (status <> 'draft' or sender_id = auth.uid())
    and partnership_id is not null
    and partnership_id = (select partnership_id from public.profiles where id = auth.uid())
  );

revoke all on function public.redeem_invite_code(text) from public, anon;
grant execute on function public.redeem_invite_code(text) to authenticated;
revoke all on function public.unlink_partner() from public, anon;
grant execute on function public.unlink_partner() to authenticated;
revoke all on function private.prepare_letter() from public, anon;
