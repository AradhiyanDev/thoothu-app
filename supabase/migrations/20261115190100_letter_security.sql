-- ---------------------------------------------------------------------------
-- Letter write protection, replies and read tracking
-- ---------------------------------------------------------------------------
create or replace function private.prepare_letter()
returns trigger
language plpgsql
security definer
set search_path = public, private
as $$
declare
  v_target public.letters%rowtype;
  v_root public.letters%rowtype;
  v_last public.letters%rowtype;
  v_root_id uuid;
begin
  new.title := btrim(new.title);
  new.content := btrim(new.content);
  -- clock_timestamp() (not now()) keeps thread ordering correct when more
  -- than one letter is inserted in a single transaction.
  new.created_at := clock_timestamp();
  new.updated_at := clock_timestamp();
  new.is_read := false;
  new.read_at := null;

  if new.reply_to_id is not null then
    select * into v_target
    from public.letters
    where id = new.reply_to_id;

    if not found then
      raise exception 'The letter being replied to does not exist'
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
    where id = v_root_id or reply_to_id = v_root_id
    order by created_at desc, id desc
    limit 1;

    if new.sender_id is distinct from v_last.recipient_id
       or new.recipient_id is distinct from v_last.sender_id then
      raise exception 'This reply is not addressed to the other person in the conversation'
        using errcode = '42501';
    end if;

    new.reply_to_id := v_root_id;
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
  -- Service-role maintenance (for example future moderation tooling) may
  -- update letters. End users are restricted below.
  if v_uid is null then
    new.updated_at := now();
    return new;
  end if;

  if v_uid is distinct from old.recipient_id then
    raise exception 'Only the recipient can mark a letter as read'
      using errcode = '42501';
  end if;

  if new.id is distinct from old.id
     or new.sender_id is distinct from old.sender_id
     or new.recipient_id is distinct from old.recipient_id
     or new.title is distinct from old.title
     or new.content is distinct from old.content
     or new.theme_id is distinct from old.theme_id
     or new.reply_to_id is distinct from old.reply_to_id
     or new.created_at is distinct from old.created_at then
    raise exception 'Only the read status of a received letter can be changed'
      using errcode = '42501';
  end if;

  if new.is_read then
    new.read_at := coalesce(old.read_at, now());
  else
    new.read_at := null;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists letters_protect_before_update on public.letters;
create trigger letters_protect_before_update
  before update on public.letters
  for each row execute function private.protect_letter_update();

-- ---------------------------------------------------------------------------
-- RPC: mark a received letter as read
-- ---------------------------------------------------------------------------
create or replace function public.mark_letter_read(p_letter_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_updated integer;
begin
  if v_uid is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  update public.letters
  set is_read = true, updated_at = now()
  where id = p_letter_id
    and recipient_id = v_uid
    and is_read = false;
  get diagnostics v_updated = row_count;

  if v_updated = 0 then
    if exists (
      select 1 from public.letters
      where id = p_letter_id and recipient_id = v_uid
    ) then
      return;
    end if;
    raise exception 'Letter not found' using errcode = 'P0002';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: home summary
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
      where recipient_id = auth.uid() and is_read = false
    ),
    'sent_count', (
      select count(*) from public.letters
      where sender_id = auth.uid()
    ),
    'received_count', (
      select count(*) from public.letters
      where recipient_id = auth.uid()
    ),
    'recent_received', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', recent.id,
          'title', recent.title,
          'person_name', recent.person_name,
          'person_avatar_url', recent.avatar_url,
          'created_at', recent.created_at,
          'is_read', recent.is_read
        )
        order by recent.created_at desc
      )
      from (
        select l.id, l.title, l.created_at, l.is_read,
               coalesce(nullif(btrim(p.full_name), ''), p.username) as person_name,
               p.avatar_url
        from public.letters l
        join public.profiles p on p.id = l.sender_id
        where l.recipient_id = auth.uid()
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
          'is_read', recent.is_read
        )
        order by recent.created_at desc
      )
      from (
        select l.id, l.title, l.created_at, l.is_read,
               coalesce(nullif(btrim(p.full_name), ''), p.username) as person_name,
               p.avatar_url
        from public.letters l
        join public.profiles p on p.id = l.recipient_id
        where l.sender_id = auth.uid()
        order by l.created_at desc
        limit 4
      ) recent
    ), '[]'::jsonb)
  );
$$;

-- ---------------------------------------------------------------------------
-- RPC: profile statistics
-- ---------------------------------------------------------------------------
create or replace function public.get_letter_stats()
returns jsonb
language sql
stable
security invoker
set search_path = public
as $$
  select jsonb_build_object(
    'sent', (
      select count(*) from public.letters where sender_id = auth.uid()
    ),
    'received', (
      select count(*) from public.letters where recipient_id = auth.uid()
    ),
    'unread', (
      select count(*) from public.letters
      where recipient_id = auth.uid() and is_read = false
    )
  );
$$;

-- ---------------------------------------------------------------------------
-- RPCs: device token lifecycle
-- ---------------------------------------------------------------------------
create or replace function public.register_device_token(
  p_fcm_token text,
  p_platform text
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
  if p_fcm_token is null or char_length(p_fcm_token) < 20 then
    raise exception 'A valid device token is required' using errcode = '22023';
  end if;
  if p_platform not in ('android', 'ios') then
    raise exception 'Unsupported platform' using errcode = '22023';
  end if;

  insert into public.user_devices (user_id, fcm_token, platform)
  values (v_uid, p_fcm_token, p_platform)
  on conflict (fcm_token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        updated_at = now();
end;
$$;

create or replace function public.remove_device_token(p_fcm_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Please sign in to continue' using errcode = '42501';
  end if;

  delete from public.user_devices
  where fcm_token = p_fcm_token
    and user_id = auth.uid();
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update on public.letters to authenticated;
grant select, insert, update, delete on public.user_devices to authenticated;
revoke all on public.notification_events from anon, authenticated;

revoke all on function public.mark_letter_read(uuid) from public, anon;
revoke all on function public.get_home_summary() from public, anon;
revoke all on function public.get_letter_stats() from public, anon;
revoke all on function public.register_device_token(text, text) from public, anon;
revoke all on function public.remove_device_token(text) from public, anon;

grant execute on function public.mark_letter_read(uuid) to authenticated;
grant execute on function public.get_home_summary() to authenticated;
grant execute on function public.get_letter_stats() to authenticated;
grant execute on function public.register_device_token(text, text) to authenticated;
grant execute on function public.remove_device_token(text) to authenticated;
