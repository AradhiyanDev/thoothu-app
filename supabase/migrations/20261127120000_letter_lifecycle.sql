-- ---------------------------------------------------------------------------
-- Letter lifecycle, drafts, attachments, archive and notification history
--
-- This migration extends the existing letter model rather than replacing it:
--   * letters gain a draft -> sent/delivered -> opened -> read lifecycle
--   * drafts are private to their author until sent
--   * each participant can archive a letter independently
--   * attachments live in a private storage bucket
--   * push notifications are still dispatched through the transactional
--     outbox introduced in 20261115190300_notifications.sql
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- Notification preferences
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column if not exists notify_new_letter boolean not null default true,
  add column if not exists notify_delivery boolean not null default true,
  add column if not exists notify_letter_read boolean not null default true,
  add column if not exists notify_partner_activity boolean not null default true;

-- ---------------------------------------------------------------------------
-- Letter lifecycle columns
-- ---------------------------------------------------------------------------
alter table public.letters
  add column if not exists status text,
  add column if not exists template_id text,
  add column if not exists sent_at timestamptz,
  add column if not exists delivered_at timestamptz,
  add column if not exists opened_at timestamptz,
  add column if not exists sender_archived_at timestamptz,
  add column if not exists recipient_archived_at timestamptz,
  add column if not exists client_token uuid;

-- Backfill existing conversations. Letters already in the table have been
-- delivered to the recipient and were either read or not.
update public.letters
set status = case when is_read then 'read' else 'delivered' end,
    sent_at = coalesce(sent_at, created_at),
    delivered_at = coalesce(delivered_at, created_at),
    opened_at = case
      when is_read then coalesce(opened_at, read_at)
      else opened_at
    end
where status is null;

alter table public.letters
  alter column status set default 'delivered',
  alter column status set not null;

alter table public.letters drop constraint if exists letters_status_valid;
alter table public.letters add constraint letters_status_valid
  check (status in ('draft', 'sent', 'delivered', 'opened', 'read'));

alter table public.letters drop constraint if exists letters_template_length;
alter table public.letters add constraint letters_template_length
  check (template_id is null or char_length(btrim(template_id)) between 1 and 64);

-- Drafts may be saved while still incomplete. Once a letter is sent the
-- existing title/content rules apply unchanged.
alter table public.letters drop constraint if exists letters_title_length;
alter table public.letters add constraint letters_title_length
  check (
    (status = 'draft' and char_length(title) <= 100)
    or (status <> 'draft' and char_length(btrim(title)) between 1 and 100)
  );

alter table public.letters drop constraint if exists letters_content_length;
alter table public.letters add constraint letters_content_length
  check (
    (status = 'draft' and char_length(content) <= 10000)
    or (status <> 'draft' and char_length(btrim(content)) between 1 and 10000)
  );

alter table public.letters drop constraint if exists letters_lifecycle_consistent;
alter table public.letters add constraint letters_lifecycle_consistent
  check (
    (status = 'draft'
      and sent_at is null
      and delivered_at is null
      and opened_at is null
      and read_at is null
      and is_read = false)
    or (status = 'sent'
      and sent_at is not null
      and opened_at is null
      and read_at is null
      and is_read = false)
    or (status = 'delivered'
      and sent_at is not null
      and delivered_at is not null
      and opened_at is null
      and read_at is null
      and is_read = false)
    or (status = 'opened'
      and sent_at is not null
      and delivered_at is not null
      and opened_at is not null
      and read_at is null
      and is_read = false)
    or (status = 'read'
      and sent_at is not null
      and delivered_at is not null
      and opened_at is not null
      and read_at is not null
      and is_read = true)
  );

create unique index if not exists letters_sender_client_token_idx
  on public.letters (sender_id, client_token)
  where client_token is not null;

create index if not exists letters_recipient_status_idx
  on public.letters (recipient_id, status, created_at desc);
create index if not exists letters_sender_status_idx
  on public.letters (sender_id, status, created_at desc);

-- ---------------------------------------------------------------------------
-- Attachments
-- ---------------------------------------------------------------------------
create table if not exists public.letter_attachments (
  id uuid primary key default gen_random_uuid(),
  letter_id uuid not null references public.letters (id) on delete cascade,
  storage_path text not null unique,
  file_name text not null,
  file_type text not null,
  file_size bigint not null default 0,
  created_at timestamptz not null default now(),
  constraint letter_attachments_path_length
    check (char_length(storage_path) between 1 and 512),
  constraint letter_attachments_name_length
    check (char_length(btrim(file_name)) between 1 and 200),
  constraint letter_attachments_type_valid
    check (file_type in ('image/jpeg', 'image/png', 'image/webp')),
  constraint letter_attachments_size_valid check (file_size >= 0)
);

create index if not exists letter_attachments_letter_idx
  on public.letter_attachments (letter_id, created_at);

alter table public.letter_attachments enable row level security;

drop policy if exists "attachments visible to letter participants"
  on public.letter_attachments;
create policy "attachments visible to letter participants"
  on public.letter_attachments for select
  to authenticated
  using (
    exists (
      select 1
      from public.letters l
      where l.id = letter_attachments.letter_id
        and (l.sender_id = auth.uid() or l.recipient_id = auth.uid())
        and (l.status <> 'draft' or l.sender_id = auth.uid())
    )
  );

drop policy if exists "senders attach files to their drafts"
  on public.letter_attachments;
create policy "senders attach files to their drafts"
  on public.letter_attachments for insert
  to authenticated
  with check (
    exists (
      select 1
      from public.letters l
      where l.id = letter_attachments.letter_id
        and l.sender_id = auth.uid()
        and l.status = 'draft'
    )
  );

drop policy if exists "senders remove files from their drafts"
  on public.letter_attachments;
create policy "senders remove files from their drafts"
  on public.letter_attachments for delete
  to authenticated
  using (
    exists (
      select 1
      from public.letters l
      where l.id = letter_attachments.letter_id
        and l.sender_id = auth.uid()
        and l.status = 'draft'
    )
  );

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'letter-attachments',
  'letter-attachments',
  false,
  8388608,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Objects are stored under <letter_id>/<random>.<ext>.
drop policy if exists "letter attachments visible to participants"
  on storage.objects;
create policy "letter attachments visible to participants"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'letter-attachments'
    and exists (
      select 1
      from public.letters l
      where l.id::text = (storage.foldername(name))[1]
        and (l.sender_id = auth.uid() or l.recipient_id = auth.uid())
        and (l.status <> 'draft' or l.sender_id = auth.uid())
    )
  );

drop policy if exists "senders upload draft attachments"
  on storage.objects;
create policy "senders upload draft attachments"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'letter-attachments'
    and exists (
      select 1
      from public.letters l
      where l.id::text = (storage.foldername(name))[1]
        and l.sender_id = auth.uid()
        and l.status = 'draft'
    )
  );

drop policy if exists "senders delete draft attachments"
  on storage.objects;
create policy "senders delete draft attachments"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'letter-attachments'
    and exists (
      select 1
      from public.letters l
      where l.id::text = (storage.foldername(name))[1]
        and l.sender_id = auth.uid()
        and l.status = 'draft'
    )
  );

-- ---------------------------------------------------------------------------
-- Notification history
-- ---------------------------------------------------------------------------
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  letter_id uuid references public.letters (id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now(),
  constraint notifications_type_valid
    check (type in (
      'letter', 'reply', 'delivered', 'opened',
      'partner_request', 'partner_connected', 'partner_unlinked'
    )),
  constraint notifications_title_length
    check (char_length(btrim(title)) between 1 and 160),
  constraint notifications_body_length
    check (char_length(btrim(body)) between 1 and 500)
);

create index if not exists notifications_user_created_idx
  on public.notifications (user_id, created_at desc);
create index if not exists notifications_user_unread_idx
  on public.notifications (user_id)
  where is_read = false;

alter table public.notifications enable row level security;

drop policy if exists "users read their notifications" on public.notifications;
create policy "users read their notifications"
  on public.notifications for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "users update their notifications" on public.notifications;
create policy "users update their notifications"
  on public.notifications for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create or replace function private.protect_notification_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;

  if new.id is distinct from old.id
     or new.user_id is distinct from old.user_id
     or new.letter_id is distinct from old.letter_id
     or new.type is distinct from old.type
     or new.title is distinct from old.title
     or new.body is distinct from old.body
     or new.created_at is distinct from old.created_at then
    raise exception 'Only the read state of a notification can be changed'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

drop trigger if exists notifications_protect_update on public.notifications;
create trigger notifications_protect_update
  before update on public.notifications
  for each row execute function private.protect_notification_update();

-- ---------------------------------------------------------------------------
-- Letter write protection and thread rules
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

  -- Used by the service role for migrations and maintenance. App clients are
  -- always authenticated and are held to the rules below.
  if v_uid is not null and new.sender_id is distinct from v_uid then
    raise exception 'Sender identity must match the signed-in user'
      using errcode = '42501';
  end if;

  -- Delivery is immediate once the row is committed: the letter is in the
  -- recipient's inbox as soon as this transaction succeeds. "sent" is kept as
  -- a valid state for compatibility with older clients.
  if new.status is null or new.status = 'sent' then
    new.status := 'delivered';
  end if;

  if new.status not in ('draft', 'delivered') then
    raise exception 'A letter cannot be created in the % state', new.status
      using errcode = '22023';
  end if;

  -- clock_timestamp() (not now()) keeps thread ordering correct when more
  -- than one letter is inserted in a single transaction.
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

    -- Serialise replies to the same thread so two simultaneous replies
    -- cannot both claim the next turn.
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
    select partner_id into v_partner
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
  end if;

  return new;
end;
$$;

drop trigger if exists letters_prepare_before_insert on public.letters;
create trigger letters_prepare_before_insert
  before insert on public.letters
  for each row execute function private.prepare_letter();

create or replace function private.protect_letter_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  -- Service-role maintenance may update letters. End users are restricted
  -- to the state machine below.
  if v_uid is null then
    new.updated_at := clock_timestamp();
    return new;
  end if;

  if new.id is distinct from old.id
     or new.sender_id is distinct from old.sender_id
     or new.recipient_id is distinct from old.recipient_id
     or new.created_at is distinct from old.created_at
     or new.client_token is distinct from old.client_token then
    raise exception 'The identity of a letter cannot be changed'
      using errcode = '42501';
  end if;

  if v_uid = old.sender_id then
    if old.status = 'draft' then
      if new.reply_to_id is distinct from old.reply_to_id
         or new.is_read is distinct from old.is_read
         or new.read_at is distinct from old.read_at
         or new.opened_at is distinct from old.opened_at
         or new.sender_archived_at is distinct from old.sender_archived_at
         or new.recipient_archived_at is distinct from old.recipient_archived_at then
        raise exception 'Only the content of a draft can be changed'
          using errcode = '42501';
      end if;

      if new.status not in ('draft', 'delivered') then
        raise exception 'A draft can only be saved or sent'
          using errcode = '22023';
      end if;

      new.title := btrim(coalesce(new.title, ''));
      new.content := btrim(coalesce(new.content, ''));

      if new.status = 'delivered' then
        if char_length(new.title) = 0 or char_length(new.content) = 0 then
          raise exception 'Add a title and a message before sending'
            using errcode = '22023';
        end if;
        new.sent_at := coalesce(old.sent_at, clock_timestamp());
        new.delivered_at := coalesce(old.delivered_at, clock_timestamp());
      else
        new.sent_at := null;
        new.delivered_at := null;
      end if;
    else
      -- A published letter is immutable; only the sender's archive flag may
      -- change.
      if new.title is distinct from old.title
         or new.content is distinct from old.content
         or new.theme_id is distinct from old.theme_id
         or new.template_id is distinct from old.template_id
         or new.status is distinct from old.status
         or new.sent_at is distinct from old.sent_at
         or new.delivered_at is distinct from old.delivered_at
         or new.opened_at is distinct from old.opened_at
         or new.read_at is distinct from old.read_at
         or new.is_read is distinct from old.is_read
         or new.reply_to_id is distinct from old.reply_to_id
         or new.recipient_archived_at is distinct from old.recipient_archived_at then
        raise exception 'A sent letter can only be archived'
          using errcode = '42501';
      end if;
    end if;
  elsif v_uid = old.recipient_id then
    if old.status = 'draft' then
      raise exception 'Drafts are only visible to their author'
        using errcode = '42501';
    end if;

    if new.title is distinct from old.title
       or new.content is distinct from old.content
       or new.theme_id is distinct from old.theme_id
       or new.template_id is distinct from old.template_id
       or new.reply_to_id is distinct from old.reply_to_id
       or new.sent_at is distinct from old.sent_at
       or new.delivered_at is distinct from old.delivered_at
       or new.sender_archived_at is distinct from old.sender_archived_at then
      raise exception 'Only the read and archive state of a received letter can be changed'
        using errcode = '42501';
    end if;

    if new.is_read then
      new.opened_at := coalesce(old.opened_at, new.opened_at, clock_timestamp());
      new.read_at := coalesce(old.read_at, new.read_at, clock_timestamp());
      new.status := 'read';
    else
      -- Read receipts are permanent; reopening never clears them.
      new.is_read := old.is_read;
      new.opened_at := old.opened_at;
      new.read_at := old.read_at;
      new.status := old.status;
    end if;
  else
    raise exception 'You are not part of this letter'
      using errcode = '42501';
  end if;

  new.updated_at := clock_timestamp();
  return new;
end;
$$;

drop trigger if exists letters_protect_before_update on public.letters;
create trigger letters_protect_before_update
  before update on public.letters
  for each row execute function private.protect_letter_update();

-- ---------------------------------------------------------------------------
-- Notification dispatch helper + letter/read receipts
-- ---------------------------------------------------------------------------
create or replace function private.dispatch_notification_event(
  p_event_id uuid,
  p_url_secret_name text
)
returns void
language plpgsql
security definer
set search_path = public, private, extensions
as $$
declare
  v_url text;
  v_secret text;
begin
  select decrypted_secret into v_url
  from vault.decrypted_secrets
  where name = p_url_secret_name
  limit 1;

  select decrypted_secret into v_secret
  from vault.decrypted_secrets
  where name = 'thoothu_webhook_secret'
  limit 1;

  if v_url is null or v_url = '' or v_secret is null or v_secret = '' then
    update public.notification_events
    set last_error = 'Notification dispatch is not configured'
    where id = p_event_id;
    return;
  end if;

  perform net.http_post(
    url := v_url,
    body := jsonb_build_object('event_id', p_event_id),
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-webhook-secret', v_secret
    ),
    timeout_milliseconds := 5000
  );
exception when others then
  update public.notification_events
  set last_error = left(SQLERRM, 500)
  where id = p_event_id;
end;
$$;

create or replace function private.enqueue_letter_notification()
returns trigger
language plpgsql
security definer
set search_path = public, private, extensions
as $$
declare
  v_published boolean := false;
  v_kind text;
  v_sender_name text;
  v_recipient_name text;
  v_pref boolean;
  v_event_id uuid;
  v_url_secret text;
begin
  if tg_op = 'INSERT' then
    v_published := new.status <> 'draft';
  elsif tg_op = 'UPDATE' then
    v_published := old.status = 'draft' and new.status <> 'draft';
  end if;

  if v_published then
    select coalesce(nullif(btrim(p.full_name), ''), p.username)
      into v_sender_name
    from public.profiles p
    where p.id = new.sender_id;

    select coalesce(nullif(btrim(p.full_name), ''), p.username)
      into v_recipient_name
    from public.profiles p
    where p.id = new.recipient_id;

    v_kind := case when new.reply_to_id is null then 'letter' else 'reply' end;

    select p.notify_new_letter into v_pref
    from public.profiles p
    where p.id = new.recipient_id;

    if coalesce(v_pref, true) then
      insert into public.notification_events (letter_id, recipient_id, kind)
      values (new.id, new.recipient_id, v_kind)
      on conflict (letter_id, kind) do nothing
      returning id into v_event_id;

      if v_event_id is not null then
        insert into public.notifications (user_id, letter_id, type, title, body)
        values (
          new.recipient_id,
          new.id,
          v_kind,
          case
            when v_kind = 'reply'
              then coalesce(v_sender_name, 'Your partner') || ' replied to your letter 💌'
            else 'You received a new letter from your partner ❤️'
          end,
          case
            when v_kind = 'reply'
              then 'Open Thoothu to read the reply.'
            else '“' || left(coalesce(new.title, ''), 120) || '” is waiting for you.'
          end
        );

        perform private.dispatch_notification_event(
          v_event_id,
          case
            when v_kind = 'reply' then 'thoothu_send_reply_url'
            else 'thoothu_send_letter_url'
          end
        );
      end if;
    end if;

    select p.notify_delivery into v_pref
    from public.profiles p
    where p.id = new.sender_id;

    if coalesce(v_pref, true) then
      insert into public.notification_events (letter_id, recipient_id, kind)
      values (new.id, new.sender_id, 'delivered')
      on conflict (letter_id, kind) do nothing
      returning id into v_event_id;

      if v_event_id is not null then
        insert into public.notifications (user_id, letter_id, type, title, body)
        values (
          new.sender_id,
          new.id,
          'delivered',
          'Your letter was delivered 💌',
          'Your letter to ' || coalesce(v_recipient_name, 'your partner') ||
            ' has arrived safely.'
        );

        perform private.dispatch_notification_event(v_event_id, 'thoothu_send_letter_url');
      end if;
    end if;
  end if;

  if tg_op = 'UPDATE' and old.read_at is null and new.read_at is not null then
    select p.notify_letter_read into v_pref
    from public.profiles p
    where p.id = new.sender_id;

    if coalesce(v_pref, true) then
      select coalesce(nullif(btrim(p.full_name), ''), p.username)
        into v_recipient_name
      from public.profiles p
      where p.id = new.recipient_id;

      insert into public.notification_events (letter_id, recipient_id, kind)
      values (new.id, new.sender_id, 'opened')
      on conflict (letter_id, kind) do nothing
      returning id into v_event_id;

      if v_event_id is not null then
        insert into public.notifications (user_id, letter_id, type, title, body)
        values (
          new.sender_id,
          new.id,
          'opened',
          'Your partner opened your letter 💌',
          '“' || left(coalesce(new.title, ''), 120) || '” was opened by ' ||
            coalesce(v_recipient_name, 'your partner') || '.'
        );

        perform private.dispatch_notification_event(v_event_id, 'thoothu_send_letter_url');
      end if;
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists letters_enqueue_notification on public.letters;
drop trigger if exists letters_enqueue_lifecycle_notification on public.letters;
create trigger letters_enqueue_lifecycle_notification
  after insert or update on public.letters
  for each row execute function private.enqueue_letter_notification();

alter table public.notification_events
  drop constraint if exists notification_events_kind_valid;
alter table public.notification_events
  add constraint notification_events_kind_valid
  check (kind in ('letter', 'reply', 'delivered', 'opened'));

alter table public.notification_events
  drop constraint if exists notification_events_letter_id_key;
create unique index if not exists notification_events_letter_kind_key
  on public.notification_events (letter_id, kind);

-- ---------------------------------------------------------------------------
-- RPC: save (create or update) a draft
-- ---------------------------------------------------------------------------
create or replace function public.save_letter_draft(
  p_recipient_id uuid default null,
  p_title text default '',
  p_content text default '',
  p_theme_id text default 'classic',
  p_template_id text default null,
  p_draft_id uuid default null
)
returns public.letters
language plpgsql
security definer
set search_path = public, private
as $$
declare
  v_uid uuid := auth.uid();
  v_partner uuid;
  v_letter public.letters%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  if p_draft_id is not null then
    select * into v_letter
    from public.letters
    where id = p_draft_id
      and sender_id = v_uid
    for update;

    if not found then
      raise exception 'Draft not found' using errcode = 'P0002';
    end if;

    if v_letter.status <> 'draft' then
      raise exception 'This letter has already been sent' using errcode = '22023';
    end if;

    update public.letters
    set title = coalesce(p_title, ''),
        content = coalesce(p_content, ''),
        theme_id = coalesce(nullif(btrim(p_theme_id), ''), theme_id),
        template_id = nullif(btrim(coalesce(p_template_id, '')), ''),
        updated_at = clock_timestamp()
    where id = p_draft_id
    returning * into v_letter;

    return v_letter;
  end if;

  select partner_id into v_partner
  from public.profiles
  where id = v_uid;

  if v_partner is null then
    raise exception 'Connect with your partner before writing letters'
      using errcode = 'P0002';
  end if;

  if p_recipient_id is not null and p_recipient_id <> v_partner then
    raise exception 'You can only exchange letters with your connected partner'
      using errcode = '42501';
  end if;

  insert into public.letters (
    sender_id,
    recipient_id,
    title,
    content,
    theme_id,
    template_id,
    status
  )
  values (
    v_uid,
    coalesce(p_recipient_id, v_partner),
    coalesce(p_title, ''),
    coalesce(p_content, ''),
    coalesce(nullif(btrim(p_theme_id), ''), 'classic'),
    nullif(btrim(coalesce(p_template_id, '')), ''),
    'draft'
  )
  returning * into v_letter;

  return v_letter;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: send a saved draft (idempotent)
-- ---------------------------------------------------------------------------
create or replace function public.send_letter_draft(p_letter_id uuid)
returns public.letters
language plpgsql
security definer
set search_path = public, private
as $$
declare
  v_uid uuid := auth.uid();
  v_letter public.letters%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select * into v_letter
  from public.letters
  where id = p_letter_id
    and sender_id = v_uid
  for update;

  if not found then
    raise exception 'Draft not found' using errcode = 'P0002';
  end if;

  -- A duplicate send request simply returns the already-sent letter.
  if v_letter.status <> 'draft' then
    return v_letter;
  end if;

  if char_length(btrim(v_letter.title)) = 0
     or char_length(btrim(v_letter.content)) = 0 then
    raise exception 'Add a title and a message before sending'
      using errcode = '22023';
  end if;

  update public.letters
  set status = 'delivered'
  where id = p_letter_id
  returning * into v_letter;

  return v_letter;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: send without saving a draft first (idempotent via client token)
-- ---------------------------------------------------------------------------
create or replace function public.send_letter_now(
  p_recipient_id uuid,
  p_title text,
  p_content text,
  p_theme_id text default 'classic',
  p_template_id text default null,
  p_reply_to_id uuid default null,
  p_client_token uuid default null
)
returns public.letters
language plpgsql
security definer
set search_path = public, private
as $$
declare
  v_uid uuid := auth.uid();
  v_partner uuid;
  v_letter public.letters%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  if p_client_token is not null then
    select * into v_letter
    from public.letters
    where sender_id = v_uid
      and client_token = p_client_token;

    if found then
      if v_letter.status = 'draft' then
        return public.send_letter_draft(v_letter.id);
      end if;
      return v_letter;
    end if;
  end if;

  select partner_id into v_partner
  from public.profiles
  where id = v_uid;

  if v_partner is null then
    raise exception 'Connect with your partner before sending letters'
      using errcode = 'P0002';
  end if;

  if v_partner <> p_recipient_id then
    raise exception 'You can only exchange letters with your connected partner'
      using errcode = '42501';
  end if;

  insert into public.letters (
    sender_id,
    recipient_id,
    title,
    content,
    theme_id,
    template_id,
    reply_to_id,
    status,
    client_token
  )
  values (
    v_uid,
    p_recipient_id,
    btrim(coalesce(p_title, '')),
    btrim(coalesce(p_content, '')),
    coalesce(nullif(btrim(p_theme_id), ''), 'classic'),
    nullif(btrim(coalesce(p_template_id, '')), ''),
    p_reply_to_id,
    'delivered',
    p_client_token
  )
  returning * into v_letter;

  return v_letter;
exception when unique_violation then
  select * into v_letter
  from public.letters
  where sender_id = v_uid
    and client_token = p_client_token;

  if found then
    return v_letter;
  end if;
  raise;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: delete a draft
-- ---------------------------------------------------------------------------
create or replace function public.delete_letter_draft(p_letter_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_deleted integer;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  delete from public.letters
  where id = p_letter_id
    and sender_id = v_uid
    and status = 'draft';

  get diagnostics v_deleted = row_count;

  if v_deleted = 0 then
    raise exception 'Draft not found' using errcode = 'P0002';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: open + read a received letter atomically (idempotent)
-- ---------------------------------------------------------------------------
create or replace function public.open_letter(p_letter_id uuid)
returns public.letters
language plpgsql
security definer
set search_path = public, private
as $$
declare
  v_uid uuid := auth.uid();
  v_letter public.letters%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select * into v_letter
  from public.letters
  where id = p_letter_id
    and recipient_id = v_uid
  for update;

  if not found then
    raise exception 'Letter not found' using errcode = 'P0002';
  end if;

  if v_letter.status = 'draft' then
    raise exception 'Letter not found' using errcode = 'P0002';
  end if;

  if v_letter.read_at is not null then
    return v_letter;
  end if;

  update public.letters
  set is_read = true,
      opened_at = coalesce(opened_at, clock_timestamp()),
      read_at = coalesce(read_at, clock_timestamp())
  where id = p_letter_id
  returning * into v_letter;

  return v_letter;
end;
$$;

-- Kept for compatibility with older app builds and existing tests.
create or replace function public.mark_letter_read(p_letter_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  perform public.open_letter(p_letter_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: archive / restore a letter for the current participant
-- ---------------------------------------------------------------------------
create or replace function public.set_letter_archived(
  p_letter_id uuid,
  p_archived boolean
)
returns public.letters
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_letter public.letters%rowtype;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  select * into v_letter
  from public.letters
  where id = p_letter_id
    and (sender_id = v_uid or recipient_id = v_uid)
    and status <> 'draft'
  for update;

  if not found then
    raise exception 'Letter not found' using errcode = 'P0002';
  end if;

  if v_letter.sender_id = v_uid then
    update public.letters
    set sender_archived_at = case
      when coalesce(p_archived, false) then coalesce(sender_archived_at, clock_timestamp())
      else null
    end
    where id = p_letter_id
    returning * into v_letter;
  else
    update public.letters
    set recipient_archived_at = case
      when coalesce(p_archived, false) then coalesce(recipient_archived_at, clock_timestamp())
      else null
    end
    where id = p_letter_id
    returning * into v_letter;
  end if;

  return v_letter;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: notification preferences
-- ---------------------------------------------------------------------------
create or replace function public.update_notification_preferences(
  p_new_letter boolean default null,
  p_delivery boolean default null,
  p_letter_read boolean default null,
  p_partner_activity boolean default null
)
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

  update public.profiles
  set notify_new_letter = coalesce(p_new_letter, notify_new_letter),
      notify_delivery = coalesce(p_delivery, notify_delivery),
      notify_letter_read = coalesce(p_letter_read, notify_letter_read),
      notify_partner_activity = coalesce(p_partner_activity, notify_partner_activity)
  where id = v_uid;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: recent letter activity (received + sent)
-- ---------------------------------------------------------------------------
create or replace function public.get_recent_letter_activity(
  p_limit integer default 8
)
returns table (
  id uuid,
  direction text,
  title text,
  status text,
  is_read boolean,
  person_id uuid,
  person_name text,
  person_avatar_url text,
  created_at timestamptz,
  sent_at timestamptz,
  delivered_at timestamptz,
  opened_at timestamptz,
  read_at timestamptz
)
language sql
stable
security invoker
set search_path = public
as $$
  with activity as (
    select
      l.id,
      'received'::text as direction,
      l.title,
      l.status,
      l.is_read,
      l.sender_id as person_id,
      coalesce(nullif(btrim(p.full_name), ''), p.username) as person_name,
      p.avatar_url as person_avatar_url,
      l.created_at,
      l.sent_at,
      l.delivered_at,
      l.opened_at,
      l.read_at
    from public.letters l
    join public.profiles p on p.id = l.sender_id
    where l.recipient_id = auth.uid()
      and l.status <> 'draft'
      and l.recipient_archived_at is null

    union all

    select
      l.id,
      'sent'::text,
      l.title,
      l.status,
      l.is_read,
      l.recipient_id,
      coalesce(nullif(btrim(p.full_name), ''), p.username),
      p.avatar_url,
      l.created_at,
      l.sent_at,
      l.delivered_at,
      l.opened_at,
      l.read_at
    from public.letters l
    join public.profiles p on p.id = l.recipient_id
    where l.sender_id = auth.uid()
      and l.status <> 'draft'
      and l.sender_archived_at is null
  )
  select *
  from activity
  order by created_at desc
  limit greatest(1, least(coalesce(p_limit, 8), 50));
$$;

-- ---------------------------------------------------------------------------
-- Home summary / profile stats now ignore drafts and archived letters
-- ---------------------------------------------------------------------------
create or replace function public.get_home_summary()
returns jsonb
language sql
stable
security invoker
set search_path = public
as $$
  select jsonb_build_object(
    'unread_count', (
      select count(*) from public.letters
      where recipient_id = auth.uid()
        and status <> 'draft'
        and is_read = false
        and recipient_archived_at is null
    ),
    'sent_count', (
      select count(*) from public.letters
      where sender_id = auth.uid()
        and status <> 'draft'
    ),
    'received_count', (
      select count(*) from public.letters
      where recipient_id = auth.uid()
        and status <> 'draft'
    ),
    'recent_received', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', recent.id,
          'title', recent.title,
          'person_name', recent.person_name,
          'person_avatar_url', recent.avatar_url,
          'created_at', recent.created_at,
          'is_read', recent.is_read,
          'status', recent.status,
          'sent_at', recent.sent_at,
          'delivered_at', recent.delivered_at,
          'opened_at', recent.opened_at,
          'read_at', recent.read_at
        )
        order by recent.created_at desc
      )
      from (
        select l.id, l.title, l.created_at, l.is_read, l.status,
               l.sent_at, l.delivered_at, l.opened_at, l.read_at,
               coalesce(nullif(btrim(p.full_name), ''), p.username) as person_name,
               p.avatar_url
        from public.letters l
        join public.profiles p on p.id = l.sender_id
        where l.recipient_id = auth.uid()
          and l.status <> 'draft'
          and l.recipient_archived_at is null
        order by l.created_at desc
        limit 4
      ) recent
    ), '[]'::jsonb),
    'recent_sent', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', recent.id,
          'title', recent.title,
          'person_name', recent.person_name,
          'person_avatar_url', recent.avatar_url,
          'created_at', recent.created_at,
          'is_read', recent.is_read,
          'status', recent.status,
          'sent_at', recent.sent_at,
          'delivered_at', recent.delivered_at,
          'opened_at', recent.opened_at,
          'read_at', recent.read_at
        )
        order by recent.created_at desc
      )
      from (
        select l.id, l.title, l.created_at, l.is_read, l.status,
               l.sent_at, l.delivered_at, l.opened_at, l.read_at,
               coalesce(nullif(btrim(p.full_name), ''), p.username) as person_name,
               p.avatar_url
        from public.letters l
        join public.profiles p on p.id = l.recipient_id
        where l.sender_id = auth.uid()
          and l.status <> 'draft'
          and l.sender_archived_at is null
        order by l.created_at desc
        limit 4
      ) recent
    ), '[]'::jsonb)
  );
$$;

create or replace function public.get_letter_stats()
returns jsonb
language sql
stable
security invoker
set search_path = public
as $$
  select jsonb_build_object(
    'sent', (
      select count(*) from public.letters
      where sender_id = auth.uid() and status <> 'draft'
    ),
    'received', (
      select count(*) from public.letters
      where recipient_id = auth.uid() and status <> 'draft'
    ),
    'unread', (
      select count(*) from public.letters
      where recipient_id = auth.uid()
        and status <> 'draft'
        and is_read = false
        and recipient_archived_at is null
    )
  );
$$;

create or replace function public.get_notification_unread_count()
returns integer
language sql
stable
security invoker
set search_path = public
as $$
  select count(*)::integer
  from public.notifications
  where user_id = auth.uid()
    and is_read = false;
$$;

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
drop policy if exists "letters readable by participants" on public.letters;
create policy "letters readable by participants"
  on public.letters for select
  to authenticated
  using (
    (sender_id = auth.uid() or recipient_id = auth.uid())
    and (status <> 'draft' or sender_id = auth.uid())
  );

drop policy if exists "letters insert as sender" on public.letters;
create policy "letters insert as sender"
  on public.letters for insert
  to authenticated
  with check (sender_id = auth.uid());

-- Recipients may update read state directly; every other transition goes
-- through the security-definer RPCs above (draft edits, send, archive).
drop policy if exists "letters participants update" on public.letters;
drop policy if exists "letters recipient updates" on public.letters;
create policy "letters recipient updates"
  on public.letters for update
  to authenticated
  using (recipient_id = auth.uid())
  with check (recipient_id = auth.uid());

drop policy if exists "senders delete draft letters" on public.letters;
create policy "senders delete draft letters"
  on public.letters for delete
  to authenticated
  using (sender_id = auth.uid() and status = 'draft');

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
grant select, insert, update, delete on public.letters to authenticated;
grant select, insert, delete on public.letter_attachments to authenticated;
grant select, update on public.notifications to authenticated;

revoke all on function public.save_letter_draft(uuid, text, text, text, text, uuid)
  from public, anon;
revoke all on function public.send_letter_draft(uuid) from public, anon;
revoke all on function public.send_letter_now(uuid, text, text, text, text, uuid, uuid)
  from public, anon;
revoke all on function public.delete_letter_draft(uuid) from public, anon;
revoke all on function public.open_letter(uuid) from public, anon;
revoke all on function public.mark_letter_read(uuid) from public, anon;
revoke all on function public.set_letter_archived(uuid, boolean) from public, anon;
revoke all on function public.update_notification_preferences(boolean, boolean, boolean, boolean)
  from public, anon;
revoke all on function public.get_recent_letter_activity(integer) from public, anon;
revoke all on function public.get_notification_unread_count() from public, anon;

grant execute on function public.save_letter_draft(uuid, text, text, text, text, uuid)
  to authenticated;
grant execute on function public.send_letter_draft(uuid) to authenticated;
grant execute on function public.send_letter_now(uuid, text, text, text, text, uuid, uuid)
  to authenticated;
grant execute on function public.delete_letter_draft(uuid) to authenticated;
grant execute on function public.open_letter(uuid) to authenticated;
grant execute on function public.mark_letter_read(uuid) to authenticated;
grant execute on function public.set_letter_archived(uuid, boolean) to authenticated;
grant execute on function public.update_notification_preferences(boolean, boolean, boolean, boolean)
  to authenticated;
grant execute on function public.get_recent_letter_activity(integer) to authenticated;
grant execute on function public.get_notification_unread_count() to authenticated;
