import { handleNotificationRequest } from '../_shared/notification_handler.ts';

// verify_jwt is disabled in supabase/config.toml because the caller is the
// database trigger, not a signed-in app user. The shared webhook secret plus
// server-side letter/recipient validation is the authentication boundary.
Deno.serve((request) =>
  handleNotificationRequest(request, 'letter')
);
