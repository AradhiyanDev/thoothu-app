-- ---------------------------------------------------------------------------
-- Fix: Change send RPC return types from composite row to jsonb
--
-- The error "We could not find what you were looking for." (PGRST116) occurs
-- because PostgREST expects a single JSON object from functions returning a
-- composite row type. When the function returns zero rows, PostgREST cannot
-- produce the expected JSON object and throws PGRST116.
--
-- Changing the return type to jsonb makes the function return a JSON object
-- that PostgREST can always handle, while the function logic remains intact.
-- ---------------------------------------------------------------------------

-- Drop and recreate send_letter_draft with jsonb return type
drop function if exists public.send_letter_draft(uuid);
create or replace function public.send_letter_draft(p_letter_id uuid)
returns jsonb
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
    return row_to_json(v_letter);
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

  return row_to_json(v_letter);
exception when unique_violation then
  select * into v_letter
  from public.letters
  where sender_id = v_uid
    and client_token = p_client_token;

  if found then
    return row_to_json(v_letter);
  end if;
  raise;
end;
$$;

-- Drop and recreate send_letter_now with jsonb return type
drop function if exists public.send_letter_now(uuid, text, text, text, text, uuid, uuid);
create or replace function public.send_letter_now(
  p_recipient_id uuid,
  p_title text,
  p_content text,
  p_theme_id text default 'classic',
  p_template_id text default null,
  p_reply_to_id uuid default null,
  p_client_token uuid default null
)
returns jsonb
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
      return row_to_json(v_letter);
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

  return row_to_json(v_letter);
exception when unique_violation then
  select * into v_letter
  from public.letters
  where sender_id = v_uid
    and client_token = p_client_token;

  if found then
    return row_to_json(v_letter);
  end if;
  raise;
end;
$$;

-- Drop and recreate open_letter with jsonb return type
drop function if exists public.open_letter(uuid);
create or replace function public.open_letter(p_letter_id uuid)
returns jsonb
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
    return row_to_json(v_letter);
  end if;

  update public.letters
  set is_read = true,
      opened_at = coalesce(opened_at, clock_timestamp()),
      read_at = coalesce(read_at, clock_timestamp())
  where id = p_letter_id
  returning * into v_letter;

  return row_to_json(v_letter);
end;
$$;
