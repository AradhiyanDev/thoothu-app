/**
 * Shared notification delivery pipeline.
 *
 * The database trigger calls the matching function with only an event id.
 * This handler verifies the shared webhook secret, atomically claims the
 * outbox event, validates the letter and recipient server-side, sends FCM
 * HTTP v1 messages to the recipient's devices, and records the outcome.
 */

import {
  type LetterRecord,
  claimNotificationEvent,
  createServiceClient,
  DatabaseError,
  finishNotificationEvent,
  getDeviceTokens,
  getLetter,
  getNotificationEvent,
  getNotificationUnreadCount,
  getProfile,
  getSenderProfile,
  type NotificationEventRecord,
  type NotificationKind,
  removeInvalidDeviceTokens,
  type SenderProfile,
} from './database.ts';
import {
  ConfigurationError,
  type FirebaseServiceAccount,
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
import {
  apiError,
  jsonResponse,
  log,
  sanitizeErrorMessage,
} from './http.ts';
import { hasValidWebhookSecret } from './security.ts';

const MAX_BODY_BYTES = 4_096;
const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

interface RequestBody {
  event_id: string;
}

interface DeliverySummary {
  total: number;
  delivered: number;
  invalid: number;
  failed: number;
}

function parseEventId(body: unknown): string | null {
  if (!body || typeof body !== 'object' || Array.isArray(body)) return null;
  const candidate = (body as Record<string, unknown>).event_id;
  if (typeof candidate !== 'string' || !UUID_PATTERN.test(candidate)) {
    return null;
  }
  return candidate.toLowerCase();
}

function displayName(
  profile: SenderProfile | null,
  fallback = 'Someone special',
): string {
  const fullName = profile?.full_name?.replace(/\s+/g, ' ').trim();
  if (fullName) return fullName.slice(0, 80);
  const username = profile?.username?.trim();
  return username ? username.slice(0, 80) : fallback;
}

function buildCopy(
  kind: NotificationKind,
  senderName: string,
  recipientName: string,
): {
  title: string;
  body: string;
} {
  switch (kind) {
    case 'reply':
      return {
        title: `${senderName} replied to your letter 💌`,
        body: 'Open Thoothu to read the reply.',
      };
    case 'delivered':
      return {
        title: 'Your letter was delivered 💌',
        body: `Your letter to ${recipientName} has arrived safely.`,
      };
    case 'opened':
      return {
        title: 'Your partner opened your letter 💌',
        body: `${recipientName} just opened your letter.`,
      };
    case 'letter':
    default:
      return {
        title: `${senderName} sent you a letter 💌`,
        body: 'A new letter is waiting for you. Tap to open it.',
      };
  }
}

async function finishSkipped(
  client: ReturnType<typeof createServiceClient>,
  eventId: string,
  reason: string,
  fields: Record<string, unknown>,
): Promise<Response> {
  await finishNotificationEvent(client, eventId, 'skipped', reason);
  log.info('notification.skipped', { event_id: eventId, reason, ...fields });
  return jsonResponse(200, {
    success: true,
    event_id: eventId,
    status: 'skipped',
    action: 'skipped',
    reason,
  });
}

function assertEventIntegrity(
  event: NotificationEventRecord,
  letter: LetterRecord,
  group: 'letter' | 'reply',
): string | null {
  const isActivity = event.kind === 'delivered' || event.kind === 'opened';

  if (group === 'reply' && event.kind !== 'reply') {
    return `Event kind "${event.kind}" was sent to the reply function`;
  }
  if (group === 'letter' && event.kind === 'reply') {
    return 'A reply event was sent to the letter function';
  }
  if (letter.status === 'draft') {
    return 'The letter has not been sent';
  }
  if (letter.sender_id === letter.recipient_id) {
    return 'The letter sender and recipient are the same account';
  }

  if (isActivity) {
    // Delivery and read receipts are addressed to the sender.
    if (event.recipient_id !== letter.sender_id) {
      return 'The event recipient does not match the letter sender';
    }
    return null;
  }

  if (event.recipient_id !== letter.recipient_id) {
    return 'The event recipient does not match the letter recipient';
  }

  const actualKind: NotificationKind = letter.reply_to_id ? 'reply' : 'letter';
  if (actualKind !== event.kind) {
    return `The letter is a ${actualKind}, but the event is a ${event.kind}`;
  }
  return null;
}

export async function handleNotificationRequest(
  request: Request,
  group: 'letter' | 'reply',
): Promise<Response> {
  const startedAt = Date.now();

  if (request.method !== 'POST') {
    return apiError(
      405,
      'method_not_allowed',
      'Only POST requests are accepted.',
    );
  }

  let webhookSecret: string;
  try {
    webhookSecret = loadWebhookSecret();
  } catch (error) {
    log.error('notification.configuration_error', {
      kind: group,
      error: sanitizeErrorMessage(error),
    });
    return apiError(
      503,
      'not_configured',
      'Notification dispatch is not configured.',
      false,
    );
  }

  if (!hasValidWebhookSecret(request, webhookSecret)) {
    log.warn('notification.unauthorized_invocation', { group });
    return apiError(401, 'unauthorized', 'A valid webhook secret is required.');
  }

  const declaredLength = Number(request.headers.get('content-length') ?? '0');
  if (Number.isFinite(declaredLength) && declaredLength > MAX_BODY_BYTES) {
    return apiError(413, 'payload_too_large', 'The request body is too large.');
  }

  let rawBody: string;
  try {
    rawBody = await request.text();
  } catch {
    return apiError(400, 'invalid_request', 'The request body could not be read.');
  }
  if (new TextEncoder().encode(rawBody).length > MAX_BODY_BYTES) {
    return apiError(413, 'payload_too_large', 'The request body is too large.');
  }

  let parsedBody: unknown;
  try {
    parsedBody = JSON.parse(rawBody);
  } catch {
    return apiError(400, 'invalid_request', 'The request body must be JSON.');
  }

  const eventId = parseEventId(parsedBody);
  if (!eventId) {
    return apiError(
      400,
      'invalid_request',
      'A valid event_id is required.',
    );
  }

  let client: ReturnType<typeof createServiceClient>;
  try {
    client = createServiceClient(loadSupabaseServiceConfig());
  } catch (error) {
    log.error('notification.configuration_error', {
      kind: group,
      event_id: eventId,
      error: sanitizeErrorMessage(error),
    });
    return apiError(
      503,
      'not_configured',
      'Notification dispatch is not configured.',
      false,
    );
  }

  let event: NotificationEventRecord | null;
  try {
    event = await claimNotificationEvent(client, eventId);
  } catch (error) {
    log.error('notification.claim_failed', {
      kind: group,
      event_id: eventId,
      error: sanitizeErrorMessage(error),
    });
    return apiError(
      500,
      'database_error',
      'The notification event could not be claimed.',
      true,
    );
  }

  if (!event) {
    try {
      const existing = await getNotificationEvent(client, eventId);
      if (!existing) {
        return apiError(404, 'event_not_found', 'Notification event not found.');
      }
      const reason = existing.status === 'processing'
        ? 'already_processing'
        : existing.status === 'pending' || existing.status === 'failed'
          ? 'retry_limit_reached'
          : 'already_completed';
      log.info('notification.not_claimable', {
        kind: group,
        event_id: eventId,
        status: existing.status,
        attempts: existing.attempts,
        reason,
      });
      return jsonResponse(200, {
        success: true,
        event_id: eventId,
        status: existing.status,
        action: 'ignored',
        reason,
      });
    } catch (error) {
      log.error('notification.load_failed', {
        kind: group,
        event_id: eventId,
        error: sanitizeErrorMessage(error),
      });
      return apiError(
        500,
        'database_error',
        'The notification event could not be loaded.',
        true,
      );
    }
  }

  const finishFailed = async (
    reason: string,
    statusCode: number,
    publicMessage: string,
    retryable: boolean,
  ): Promise<Response> => {
    try {
      await finishNotificationEvent(client, eventId, 'failed', reason);
    } catch (error) {
      log.error('notification.finish_failed', {
        kind: group,
        event_id: eventId,
        error: sanitizeErrorMessage(error),
      });
    }
    log.error('notification.failed', {
      kind: group,
      event_id: eventId,
      letter_id: event?.letter_id,
      error: reason,
    });
    return apiError(statusCode, 'delivery_failed', publicMessage, retryable);
  };

  let letter: LetterRecord | null;
  let sender: SenderProfile | null;
  let recipient: SenderProfile | null;
  try {
    letter = await getLetter(client, event.letter_id);
    sender = letter
      ? await getSenderProfile(client, letter.sender_id)
      : null;
    recipient = letter
      ? await getProfile(client, letter.recipient_id)
      : null;
  } catch (error) {
    return finishFailed(
      sanitizeErrorMessage(error),
      500,
      'The letter could not be verified.',
      true,
    );
  }

  if (!letter) {
    return finishSkipped(client, eventId, 'Letter no longer exists', {
      kind: group,
    });
  }

  const integrityProblem = assertEventIntegrity(
    event,
    letter,
    group,
  );
  if (integrityProblem) {
    return finishFailed(
      integrityProblem,
      409,
      'The notification event is inconsistent.',
      false,
    );
  }

  let tokens: string[];
  try {
    tokens = await getDeviceTokens(client, event.recipient_id);
  } catch (error) {
    return finishFailed(
      sanitizeErrorMessage(error),
      500,
      'The recipient devices could not be loaded.',
      true,
    );
  }

  if (tokens.length === 0) {
    return finishSkipped(client, eventId, 'No registered devices', {
      kind: group,
      recipient_id: event.recipient_id,
    });
  }

  let account: FirebaseServiceAccount;
  try {
    account = loadFirebaseServiceAccount();
  } catch (error) {
    if (error instanceof ConfigurationError) {
      return finishFailed(
        error.message,
        503,
        'Push notification credentials are not configured.',
        true,
      );
    }
    throw error;
  }

  let accessToken: string;
  try {
    accessToken = await getGoogleAccessToken(account);
  } catch (error) {
    if (error instanceof FcmAuthenticationError || error instanceof ConfigurationError) {
      return finishFailed(
        sanitizeErrorMessage(error),
        503,
        'Push notification authentication failed.',
        true,
      );
    }
    return finishFailed(
      sanitizeErrorMessage(error),
      500,
      'Push notification delivery failed.',
      true,
    );
  }

  const senderName = displayName(sender);
  const recipientName = displayName(recipient, 'your partner');
  const copy = buildCopy(event.kind, senderName, recipientName);

  let badge = 1;
  try {
    badge = await getNotificationUnreadCount(client, event.recipient_id);
  } catch (error) {
    log.warn('notification.badge_count_failed', {
      kind: group,
      event_id: eventId,
      error: sanitizeErrorMessage(error),
    });
  }

  const results = await Promise.all(
    tokens.map(async (token) => {
      const message = buildFcmMessage({
        token,
        title: copy.title,
        body: copy.body,
        letterId: letter.id,
        eventId: event.id,
        kind: event.kind,
        badge: Math.max(0, badge),
      });

      let result = await sendFcmMessage(account.projectId, accessToken, message);

      // Access tokens can expire between cache checks. Refresh once and retry
      // the individual message before treating it as a failure.
      if (!result.ok && result.status === 401) {
        try {
          accessToken = await getGoogleAccessToken(account, true);
          result = await sendFcmMessage(account.projectId, accessToken, message);
        } catch (error) {
          result = {
            ok: false,
            kind: 'transient',
            status: 0,
            code: 'OAUTH_REFRESH_FAILED',
            message: sanitizeErrorMessage(error),
          };
        }
      }

      return { token, result };
    }),
  );

  const invalidTokens = results
    .filter((entry) => !entry.result.ok && entry.result.kind === 'invalid_token')
    .map((entry) => entry.token);
  const failures = results.filter(
    (entry) => !entry.result.ok && entry.result.kind !== 'invalid_token',
  );

  if (invalidTokens.length > 0) {
    try {
      await removeInvalidDeviceTokens(
        client,
        event.recipient_id,
        invalidTokens,
      );
      log.info('notification.invalid_tokens_removed', {
        kind: group,
        event_id: eventId,
        count: invalidTokens.length,
      });
    } catch (error) {
      log.warn('notification.invalid_token_cleanup_failed', {
        kind: group,
        event_id: eventId,
        error: sanitizeErrorMessage(error),
      });
    }
  }

  const summary: DeliverySummary = {
    total: results.length,
    delivered: results.filter((entry) => entry.result.ok).length,
    invalid: invalidTokens.length,
    failed: failures.length,
  };

  const failureSummary = failures
    .map((entry) => {
      const result = entry.result;
      return result.ok
        ? ''
        : `${result.code ?? result.status}: ${sanitizeErrorMessage(result.message, 120)}`;
    })
    .filter(Boolean)
    .slice(0, 3)
    .join(' | ');

  let status: 'sent' | 'failed' | 'skipped';
  let errorSummary: string | null = null;
  let reason: string | null = null;

  if (summary.delivered > 0) {
    status = 'sent';
    if (summary.failed > 0) {
      errorSummary = `Partially delivered (${summary.delivered}/${summary.total}): ${failureSummary}`;
    }
  } else if (summary.invalid === summary.total) {
    status = 'skipped';
    reason = 'All device tokens are invalid';
  } else {
    status = 'failed';
    errorSummary = failureSummary || 'No notification could be delivered';
  }

  try {
    await finishNotificationEvent(client, eventId, status, errorSummary ?? reason);
  } catch (error) {
    log.error('notification.finish_failed', {
      kind: group,
      event_id: eventId,
      error: sanitizeErrorMessage(error),
    });
    return apiError(
      500,
      'database_error',
      'The notification outcome could not be recorded.',
      true,
    );
  }

  log.info('notification.processed', {
    kind: group,
    event_id: eventId,
    letter_id: letter.id,
    status,
    ...summary,
    duration_ms: Date.now() - startedAt,
  });

  if (status === 'failed') {
    return apiError(
      502,
      'delivery_failed',
      'The notification could not be delivered.',
      true,
    );
  }

  return jsonResponse(200, {
    success: true,
    event_id: eventId,
    letter_id: letter.id,
    kind: event.kind,
    status,
    action: status === 'sent' ? 'delivered' : 'skipped',
    reason,
    devices: summary,
  });
}

export { DatabaseError, ConfigurationError };
