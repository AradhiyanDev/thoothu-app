/**
 * Firebase Cloud Messaging HTTP v1 client.
 *
 * Uses the service account's JWT bearer flow with Web Crypto, so the function
 * needs no third-party Firebase SDK. Access tokens are cached in memory for
 * the lifetime of the isolate.
 */

import type { FirebaseServiceAccount } from './env.ts';
import { ConfigurationError } from './env.ts';

const TOKEN_ENDPOINT = 'https://oauth2.googleapis.com/token';
const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';
const TOKEN_REFRESH_MARGIN_MS = 60_000;

export class FcmAuthenticationError extends Error {
  constructor(message: string, cause?: unknown) {
    super(message, { cause });
    this.name = 'FcmAuthenticationError';
  }
}

export interface FcmMessageInput {
  token: string;
  title: string;
  body: string;
  letterId: string;
  eventId: string;
  kind: 'letter' | 'reply' | 'delivered' | 'opened';
  badge: number;
}

export type FcmSendResult =
  | { ok: true; messageId: string | null }
  | {
    ok: false;
    kind: 'invalid_token' | 'transient' | 'permanent';
    status: number;
    code: string | null;
    message: string;
  };

interface CachedAccessToken {
  accessToken: string;
  expiresAt: number;
}

let cachedToken: CachedAccessToken | null = null;

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === 'string' ? new TextEncoder().encode(input) : input;
  let binary = '';
  const chunkSize = 0x8000;
  for (let offset = 0; offset < bytes.length; offset += chunkSize) {
    binary += String.fromCharCode(...bytes.subarray(offset, offset + chunkSize));
  }
  return btoa(binary)
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
}

function pemToPkcs8Bytes(pem: string): Uint8Array<ArrayBuffer> {
  const base64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, '')
    .replace(/-----END PRIVATE KEY-----/g, '')
    .replace(/\s+/g, '');
  if (!base64) {
    throw new ConfigurationError('FIREBASE_PRIVATE_KEY is empty.');
  }

  try {
    const binary = atob(base64);
    const bytes = new Uint8Array(new ArrayBuffer(binary.length));
    for (let index = 0; index < binary.length; index += 1) {
      bytes[index] = binary.charCodeAt(index);
    }
    return bytes;
  } catch {
    throw new ConfigurationError('FIREBASE_PRIVATE_KEY is not valid base64.');
  }
}

async function createSignedAssertion(
  account: FirebaseServiceAccount,
): Promise<string> {
  const nowSeconds = Math.floor(Date.now() / 1000);
  const header = { alg: 'RS256', typ: 'JWT' };
  const payload = {
    iss: account.clientEmail,
    scope: FCM_SCOPE,
    aud: TOKEN_ENDPOINT,
    iat: nowSeconds,
    exp: nowSeconds + 3600,
  };

  const unsigned = `${base64UrlEncode(JSON.stringify(header))}.${
    base64UrlEncode(JSON.stringify(payload))
  }`;

  let key: CryptoKey;
  try {
    key = await crypto.subtle.importKey(
      'pkcs8',
      pemToPkcs8Bytes(account.privateKeyPem),
      { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
      false,
      ['sign'],
    );
  } catch {
    throw new ConfigurationError(
      'FIREBASE_PRIVATE_KEY could not be imported. Use a PKCS#8 key.',
      ['FIREBASE_PRIVATE_KEY'],
    );
  }

  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  );

  return `${unsigned}.${base64UrlEncode(new Uint8Array(signature))}`;
}

export async function getGoogleAccessToken(
  account: FirebaseServiceAccount,
  forceRefresh = false,
): Promise<string> {
  if (
    !forceRefresh &&
    cachedToken &&
    cachedToken.expiresAt - TOKEN_REFRESH_MARGIN_MS > Date.now()
  ) {
    return cachedToken.accessToken;
  }

  const assertion = await createSignedAssertion(account);
  let response: Response;
  try {
    response = await fetch(TOKEN_ENDPOINT, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion,
      }),
    });
  } catch (error) {
    throw new FcmAuthenticationError(
      'Could not reach Google OAuth while refreshing the FCM token.',
      error,
    );
  }

  const text = await response.text();
  let payload: Record<string, unknown> = {};
  try {
    payload = JSON.parse(text) as Record<string, unknown>;
  } catch {
    // Keep the raw error below; it is sanitized before being surfaced.
  }

  if (!response.ok) {
    const description =
      typeof payload.error_description === 'string'
        ? payload.error_description
        : typeof payload.error === 'string'
          ? payload.error
          : `HTTP ${response.status}`;
    throw new FcmAuthenticationError(
      `Google OAuth rejected the FCM credentials: ${description}`,
    );
  }

  const accessToken = payload.access_token;
  const expiresIn = Number(payload.expires_in ?? 3600);
  if (typeof accessToken !== 'string' || accessToken.length < 20) {
    throw new FcmAuthenticationError(
      'Google OAuth returned an invalid access token.',
    );
  }

  cachedToken = {
    accessToken,
    expiresAt: Date.now() +
      (Number.isFinite(expiresIn) && expiresIn > 60 ? expiresIn : 3600) * 1000,
  };
  return accessToken;
}

export function buildFcmMessage(input: FcmMessageInput): Record<string, unknown> {
  const data: Record<string, string> = {
    letter_id: input.letterId,
    event_id: input.eventId,
    kind: input.kind,
  };

  return {
    message: {
      token: input.token,
      notification: {
        title: input.title,
        body: input.body,
      },
      data,
      android: {
        priority: 'HIGH',
        ttl: '604800s',
        collapse_key: `${input.letterId}:${input.kind}`,
        notification: {
          channel_id: 'love_letters',
          sound: 'default',
          default_vibrate_timings: true,
          tag: `${input.letterId}:${input.kind}`,
          notification_count: input.badge,
        },
      },
      apns: {
        headers: {
          'apns-priority': '10',
          'apns-collapse-id': `${input.letterId}:${input.kind}`,
        },
        payload: {
          aps: {
            sound: 'default',
            badge: input.badge,
            'thread-id': input.letterId,
          },
        },
      },
    },
  };
}

interface FcmErrorPayload {
  error?: {
    status?: string;
    message?: string;
    details?: Array<{
      '@type'?: string;
      errorCode?: string;
      reason?: string;
    }>;
  };
}

function classifyFcmFailure(
  status: number,
  payload: FcmErrorPayload,
): FcmSendResult {
  const providerMessage =
    typeof payload.error?.message === 'string'
      ? payload.error.message
      : `FCM request failed with HTTP ${status}`;
  const rawCode =
    payload.error?.status ??
    payload.error?.details?.find((detail) => detail.errorCode)?.errorCode ??
    null;
  const code = typeof rawCode === 'string' ? rawCode : null;

  const normalizedMessage = providerMessage.toLowerCase();
  const tokenProblem =
    normalizedMessage.includes('registration token') &&
    (normalizedMessage.includes('not a valid') ||
      normalizedMessage.includes('not registered') ||
      normalizedMessage.includes('unregistered'));

  const invalidToken = status === 404 ||
    code === 'UNREGISTERED' ||
    code === 'SENDER_ID_MISMATCH' ||
    (status === 400 && tokenProblem);

  if (invalidToken) {
    return {
      ok: false,
      kind: 'invalid_token',
      status,
      code,
      message: providerMessage,
    };
  }

  if (status === 429 || status >= 500 || status === 0) {
    return {
      ok: false,
      kind: 'transient',
      status,
      code,
      message: providerMessage,
    };
  }

  return {
    ok: false,
    kind: 'permanent',
    status,
    code,
    message: providerMessage,
  };
}

export async function sendFcmMessage(
  projectId: string,
  accessToken: string,
  message: Record<string, unknown>,
): Promise<FcmSendResult> {
  let response: Response;
  try {
    response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${
        encodeURIComponent(projectId)
      }/messages:send`,
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(message),
      },
    );
  } catch (error) {
    return {
      ok: false,
      kind: 'transient',
      status: 0,
      code: 'NETWORK_ERROR',
      message: error instanceof Error ? error.message : 'Network error',
    };
  }

  const text = await response.text();
  let payload: FcmErrorPayload & { name?: string } = {};
  try {
    payload = JSON.parse(text) as FcmErrorPayload & { name?: string };
  } catch {
    // Non-JSON responses are handled as provider failures below.
  }

  if (response.ok) {
    return {
      ok: true,
      messageId: typeof payload.name === 'string' ? payload.name : null,
    };
  }

  return classifyFcmFailure(response.status, payload);
}
