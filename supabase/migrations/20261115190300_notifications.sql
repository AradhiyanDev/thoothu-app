-- ---------------------------------------------------------------------------
-- Transactional notification outbox
--
-- The letter insert and the notification event commit in the same transaction,
-- so a notification can never be sent for a letter that was rolled back.
-- When the dispatch URL and webhook secret are configured in Supabase Vault,
-- pg_net invokes the matching Edge Function immediately. If dispatch is not
-- configured yet, the event stays pending and can be replayed later.
-- ---------------------------------------------------------------------------
create or replace function private.enqueue_letter_notification()
returns trigger
language plpgsql
security definer
set search_path = public, private, extensions
as $$
declare
  v_kind text;
  v_event_id uuid;
  v_url text;
  v_secret text;
begin
  v_kind := case when new.reply_to_id is null then 'letter' else 'reply' end;

  insert into public.notification_events (letter_id, recipient_id, kind)
  values (new.id, new.recipient_id, v_kind)
  on conflict (letter_id) do nothing
  returning id into v_event_id;

  if v_event_id is null then
    return new;
  end if;

  begin
    select decrypted_secret into v_url
    from vault.decrypted_secrets
    where name = case
      when v_kind = 'reply' then 'thoothu_send_reply_url'
      else 'thoothu_send_letter_url'
    end
    limit 1;

    select decrypted_secret into v_secret
    from vault.decrypted_secrets
    where name = 'thoothu_webhook_secret'
    limit 1;

    if v_url is null or v_url = '' or v_secret is null or v_secret = '' then
      update public.notification_events
      set last_error = 'Notification dispatch is not configured'
      where id = v_event_id;
      return new;
    end if;

    perform net.http_post(
      url := v_url,
      body := jsonb_build_object('event_id', v_event_id),
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'x-webhook-secret', v_secret
      ),
      timeout_milliseconds := 5000
    );
  exception when others then
    update public.notification_events
    set last_error = left(SQLERRM, 500)
    where id = v_event_id;
  end;

  return new;
end;
$$;

drop trigger if exists letters_enqueue_notification on public.letters;
create trigger letters_enqueue_notification
  after insert on public.letters
  for each row execute function private.enqueue_letter_notification();

-- Replays pending/failed notifications. Intended for a pg_cron job or the
-- service role after a temporary outage. Never exposed to app clients.
create or replace function private.dispatch_pending_notifications(
  p_limit integer default 50
)
returns integer
language plpgsql
security definer
set search_path = public, private, extensions
as $$
declare
  v_event record;
  v_url text;
  v_secret text;
  v_count integer := 0;
begin
  select decrypted_secret into v_secret
  from vault.decrypted_secrets
  where name = 'thoothu_webhook_secret'
  limit 1;

  if v_secret is null then
    return 0;
  end if;

  for v_event in
    select id, kind
    from public.notification_events
    where status in ('pending', 'failed')
      and attempts < 5
      and created_at > now() - interval '7 days'
    order by created_at asc
    limit greatest(1, least(p_limit, 500))
  loop
    select decrypted_secret into v_url
    from vault.decrypted_secrets
    where name = case
      when v_event.kind = 'reply' then 'thoothu_send_reply_url'
      else 'thoothu_send_letter_url'
    end
    limit 1;

    if v_url is null or v_url = '' then
      continue;
    end if;

    perform net.http_post(
      url := v_url,
      body := jsonb_build_object('event_id', v_event.id),
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'x-webhook-secret', v_secret
      ),
      timeout_milliseconds := 5000
    );
    v_count := v_count + 1;
  end loop;

  return v_count;
exception when others then
  return v_count;
end;
$$;

revoke all on function private.dispatch_pending_notifications(integer)
  from public, anon, authenticated;
grant execute on function private.dispatch_pending_notifications(integer)
  to service_role;
