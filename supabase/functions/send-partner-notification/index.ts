import { handlePartnerNotificationRequest } from '../_shared/partner_notification_handler.ts';

Deno.serve((request) =>
  handlePartnerNotificationRequest(request)
);
