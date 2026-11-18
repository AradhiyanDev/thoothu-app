import {
  createServiceClient,
  getDeviceTokens,
  removeInvalidDeviceTokens,
} from './database.ts';
import {
  ConfigurationError,
  loadFirebaseServiceAccount,
  loadSupabaseServiceConfig,
  loadWebhookSecret,
} from './env.ts';
import {
  buildFcmMessage,
  FcmAuthenticationError,
  getGoogleAccessToken,
  sendFcmMessage,
} from './fcm.ts';
import { apiError, jsonResponse, log, sanitizeErrorMessage } from './http.ts';
import { hasValidWebhookSecret } from './security.ts';

const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

interface RequestBody {
  recipient_id: string;
  title: string;
  body: string;
  request_id?: string;
}

export async function handlePartnerNotificationRequest(
  request: Request,
): Promise<Response> {
  if (request.method !== 'POST') {
    return apiError(405, 'method_not_allowed', 'Only POST requests are accepted.');
  }

  let webhookSecret: string;
  try {
    webhookSecret = loadWebhookSecret();
  } catch {
    return apiError(503, 'not_configured', 'Notification dispatch is not configured.', false);
  }

  if (!hasValidWebhookSecret(request, webhookSecret)) {
    return apiError(401, 'unauthorized', 'A valid webhook secret is required.');
  }

  let rawBody: string;
  try {
    rawBody = await request.text();
  } catch {
    return apiError(400, 'invalid_request', 'The request body could not be read.');
  }

  let parsed: unknown;
  try {
    parsed = JSON.parse(rawBody);
  } catch {
    return apiError(400, 'invalid_request', 'The request body must be JSON.');
  }

  const body = parsed as Partial<RequestBody>;
  if (
    typeof body.recipient_id !== 'string' ||
    !UUID_PATTERN.test(body.recipient_id) ||
    typeof body.title !== 'string' ||
    typeof body.body !== 'string'
  ) {
    return apiError(400, 'invalid_request', 'recipient_id, title and body are required.');
  }

  const recipientId = body.recipient_id.toLowerCase();

  let client;
  try {
    client = createServiceClient(loadSupabaseServiceConfig());
  } catch {
    return apiError(503, 'not_configured', 'Notification dispatch is not configured.', false);
  }

  let tokens: string[];
  try {
    tokens = await getDeviceTokens(client, recipientId);
  } catch (error) {
    log.error('partner.notification.tokens_failed', {
      recipient_id: recipientId,
      error: sanitizeErrorMessage(error),
    });
    return apiError(500, 'database_error', 'The recipient devices could not be loaded.', true);
  }

  if (tokens.length === 0) {
    return jsonResponse(200, { success: true, status: 'skipped', reason: 'no_devices' });
  }

  let account;
  try {
    account = loadFirebaseServiceAccount();
  } catch {
    return apiError(503, 'not_configured', 'Push notification credentials are not configured.', false);
  }

  let accessToken: string;
  try {
    accessToken = await getGoogleAccessToken(account);
  } catch (error) {
    return apiError(503, 'not_configured', 'Push notification authentication failed.', true);
  }

  const results = await Promise.all(
    tokens.map(async (token) => {
      const message = {
        message: {
          token,
          notification: { title: body.title, body: body.body },
          data: {
            kind: 'partner',
            ...(body.request_id ? { request_id: body.request_id } : {}),
          },
          android: {
            priority: 'HIGH',
            notification: { channel_id: 'love_letters', sound: 'default' },
          },
          apns: { payload: { aps: { sound: 'default', badge: 1 } } },
        },
      };
      let result = await sendFcmMessage(account.projectId, accessToken, message);
      if (!result.ok && result.status === 401) {
        try {
          accessToken = await getGoogleAccessToken(account, true);
          result = await sendFcmMessage(account.projectId, accessToken, message);
        } catch (error) {
          result = { ok: false, kind: 'transient', status: 0, code: 'OAUTH_REFRESH_FAILED', message: sanitizeErrorMessage(error) };
        }
      }
      return { token, result };
    }),
  );

  const invalidTokens = results
    .filter((e) => !e.result.ok && e.result.kind === 'invalid_token')
    .map((e) => e.token);
  if (invalidTokens.length > 0) {
    try {
      await removeInvalidDeviceTokens(client, recipientId, invalidTokens);
    } catch {
      // ignore
    }
  }

  const delivered = results.filter((e) => e.result.ok).length;
  log.info('partner.notification.processed', {
    recipient_id: recipientId,
    total: results.length,
    delivered,
  });

  return jsonResponse(200, { success: true, delivered, total: results.length });
}
