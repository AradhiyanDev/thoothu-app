-- Add request_id to partner notification payloads so taps can deep-link.
create or replace function private.enqueue_partner_request_notification()
returns trigger
language plpgsql
security definer
set search_path = public, private, extensions
as $$
declare
  v_url text;
  v_secret text;
begin
  begin
    select decrypted_secret into v_url
    from vault.decrypted_secrets
    where name = 'thoothu_send_partner_url'
    limit 1;

    select decrypted_secret into v_secret
    from vault.decrypted_secrets
    where name = 'thoothu_webhook_secret'
    limit 1;

    if v_url is null or v_url = '' or v_secret is null or v_secret = '' then
      return new;
    end if;

    perform net.http_post(
      url := v_url,
      body := jsonb_build_object(
        'recipient_id', new.to_user,
        'title', 'New partner request ❤️',
        'body', 'Someone wants to connect with you on Thoodhu.',
        'request_id', new.id
      ),
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'x-webhook-secret', v_secret
      ),
      timeout_milliseconds := 5000
    );
  exception when others then
    null;
  end;

  return new;
end;
$$;

create or replace function private.notify_partner_request_response()
returns trigger
language plpgsql
security definer
set search_path = public, private, extensions
as $$
declare
  v_url text;
  v_secret text;
  v_title text;
  v_body text;
  v_recipient uuid;
begin
  if new.status = old.status then
    return new;
  end if;

  if new.status not in ('accepted', 'rejected') then
    return new;
  end if;

  v_recipient := new.from_user;
  if new.status = 'accepted' then
    v_title := 'Partner request accepted! ❤️';
    v_body := 'You are now connected. Start sharing letters.';
  else
    v_title := 'Partner request declined';
    v_body := 'Your partner request was not accepted.';
  end if;

  begin
    select decrypted_secret into v_url
    from vault.decrypted_secrets
    where name = 'thoothu_send_partner_url'
    limit 1;

    select decrypted_secret into v_secret
    from vault.decrypted_secrets
    where name = 'thoothu_webhook_secret'
    limit 1;

    if v_url is null or v_url = '' or v_secret is null or v_secret = '' then
      return new;
    end if;

    perform net.http_post(
      url := v_url,
      body := jsonb_build_object(
        'recipient_id', v_recipient,
        'title', v_title,
        'body', v_body,
        'request_id', new.id
      ),
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'x-webhook-secret', v_secret
      ),
      timeout_milliseconds := 5000
    );
  exception when others then
    null;
  end;

  return new;
end;
$$;
