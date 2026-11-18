-- ---------------------------------------------------------------------------
-- Notification dispatch RPCs used by the Edge Functions.
--
-- The Edge Functions authenticate with the service role, so these functions
-- are not callable by app clients. They keep the claim/complete transition
-- atomic. A stale "processing" event can be reclaimed after ten minutes; this
-- is deliberately at-least-once delivery.
-- ---------------------------------------------------------------------------
create or replace function public.claim_notification_event(p_event_id uuid)
returns setof public.notification_events
language sql
security definer
set search_path = public
as $$
  update public.notification_events
  set status = 'processing',
      attempts = attempts + 1,
      processed_at = now(),
      last_error = null
  where id = p_event_id
    and attempts < 5
    and (
      status in ('pending', 'failed')
      or (
        status = 'processing'
        and processed_at < now() - interval '10 minutes'
      )
    )
  returning *;
$$;

create or replace function public.finish_notification_event(
  p_event_id uuid,
  p_status text,
  p_error text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_status not in ('sent', 'failed', 'skipped') then
    raise exception 'Invalid notification status: %', p_status
      using errcode = '22023';
  end if;

  update public.notification_events
  set status = p_status,
      last_error = nullif(left(btrim(p_error), 500), ''),
      processed_at = now()
  where id = p_event_id
    and status = 'processing';

  return found;
end;
$$;

revoke all on function public.claim_notification_event(uuid)
  from public, anon, authenticated;
revoke all on function public.finish_notification_event(uuid, text, text)
  from public, anon, authenticated;

grant execute on function public.claim_notification_event(uuid)
  to service_role;
grant execute on function public.finish_notification_event(uuid, text, text)
  to service_role;
