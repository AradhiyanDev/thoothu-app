-- ---------------------------------------------------------------------------
-- Follow-up fix: finish converting remaining letter RPCs that return composite
-- row types to jsonb, and restore execution grants removed by the DROP/CREATE
-- statements in 20261130120000_letter_rpc_jsonb_return.sql.
--
-- PostgREST raises PGRST116 ("JSON object requested, multiple (or no) rows
-- returned") when a client invokes a function declared to return a composite row
-- type and the result cannot be shaped into a single JSON object. Returning
-- jsonb via row_to_json gives PostgREST a plain JSON object it can always resolve.
--
-- This migration completes the conversion for the draft-save and archive RPCs,
-- which use the exact same client-side pattern (_idOf -> _letterById) and are
-- therefore exposed to the same PGRST116 failure.
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- RPC: save (create or update) a draft -> jsonb
-- ---------------------------------------------------------------------------
drop function if exists public.save_letter_draft(uuid, text, text, text, text, uuid);
create or replace function public.save_letter_draft(
  p_recipient_id uuid default null,
  p_title text default '',
  p_content text default '',
  p_theme_id text default 'classic',
  p_template_id text default null,
  p_draft_id uuid default null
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

    return row_to_json(v_letter);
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

  return row_to_json(v_letter);
end;
$$;

-- ---------------------------------------------------------------------------
-- RPC: archive / restore a letter -> jsonb
-- ---------------------------------------------------------------------------
drop function if exists public.set_letter_archived(uuid, boolean);
create or replace function public.set_letter_archived(
  p_letter_id uuid,
  p_archived boolean
)
returns jsonb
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

  return row_to_json(v_letter);
end;
$$;

-- ---------------------------------------------------------------------------
-- Restore execution grants.
--
-- DROP FUNCTION removes the function along with its ACL; CREATE FUNCTION then
-- applies default grants again (EXECUTE to PUBLIC), which would re-open the RPCs.
-- Re-apply the locked-down grants from the original letter lifecycle migration.
-- ---------------------------------------------------------------------------
revoke all on function public.save_letter_draft(uuid, text, text, text, text, uuid) from public, anon;
grant execute on function public.save_letter_draft(uuid, text, text, text, text, uuid) to authenticated;

revoke all on function public.send_letter_draft(uuid) from public, anon;
grant execute on function public.send_letter_draft(uuid) to authenticated;

revoke all on function public.send_letter_now(uuid, text, text, text, text, uuid, uuid) from public, anon;
grant execute on function public.send_letter_now(uuid, text, text, text, text, uuid, uuid) to authenticated;

revoke all on function public.open_letter(uuid) from public, anon;
grant execute on function public.open_letter(uuid) to authenticated;

revoke all on function public.set_letter_archived(uuid, boolean) from public, anon;
grant execute on function public.set_letter_archived(uuid, boolean) to authenticated;

revoke all on function public.delete_letter_draft(uuid) from public, anon;
grant execute on function public.delete_letter_draft(uuid) to authenticated;

revoke all on function public.mark_letter_read(uuid) from public, anon;
grant execute on function public.mark_letter_read(uuid) to authenticated;
