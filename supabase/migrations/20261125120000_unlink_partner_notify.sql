-- Add push notification on partner disconnect.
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

  update public.profiles set partner_id = null where id = v_uid;
  update public.profiles set partner_id = null where id = v_partner;

  -- Best-effort push notification to the former partner.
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

revoke all on function public.unlink_partner() from public, anon;
grant execute on function public.unlink_partner() to authenticated;
