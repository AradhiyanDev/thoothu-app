-- ---------------------------------------------------------------------------
-- Fix: register the missing vault secrets so letter/reply push dispatch works.
--
-- The edge functions (send-letter-notification, send-reply-notification) are
-- deployed and active, but the dispatch helper reads the webhook URL from
-- vault secrets named thoothu_send_letter_url / thoothu_send_reply_url, which
-- were never created. As a result every notification_event failed with
-- "Notification dispatch is not configured" and no push was ever sent.
-- ---------------------------------------------------------------------------

do $$
begin
  if not exists (select 1 from vault.secrets where name = 'thoothu_send_letter_url') then
    perform vault.create_secret(
      'https://arzirifadwivtprzgnsu.supabase.co/functions/v1/send-letter-notification',
      'thoothu_send_letter_url',
      'Webhook URL for letter delivery push notifications'
    );
  end if;

  if not exists (select 1 from vault.secrets where name = 'thoothu_send_reply_url') then
    perform vault.create_secret(
      'https://arzirifadwivtprzgnsu.supabase.co/functions/v1/send-reply-notification',
      'thoothu_send_reply_url',
      'Webhook URL for reply push notifications'
    );
  end if;
end;
$$;
