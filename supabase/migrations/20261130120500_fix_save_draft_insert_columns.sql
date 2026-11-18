-- ---------------------------------------------------------------------------
-- Fix: save_letter_draft INSERT had 7 values but only 6 target columns
-- (template_id was missing from the column list), causing
-- "INSERT has more expressions than target columns."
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

  return row_to_json(v_letter);
end;
$$;

revoke all on function public.save_letter_draft(uuid, text, text, text, text, uuid) from public, anon;
grant execute on function public.save_letter_draft(uuid, text, text, text, text, uuid) to authenticated;
