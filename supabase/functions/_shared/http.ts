/** Small HTTP/response helpers shared by both notification functions. */

export type ErrorCode =
  | 'invalid_request'
  | 'method_not_allowed'
  | 'payload_too_large'
  | 'unauthorized'
  | 'not_configured'
  | 'event_not_found'
  | 'database_error'
  | 'delivery_failed'
  | 'internal_error';

export interface ApiErrorBody {
  success: false;
  error: {
    code: ErrorCode;
    message: string;
    retryable: boolean;
  };
}

export function jsonResponse(
  status: number,
  body: unknown,
  headers: Record<string, string> = {},
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
      ...headers,
    },
  });
}

export function apiError(
  status: number,
  code: ErrorCode,
  message: string,
  retryable = false,
): Response {
  const body: ApiErrorBody = {
    success: false,
    error: { code, message, retryable },
  };
  return jsonResponse(status, body);
}

type LogFields = Record<string, unknown>;

function writeLog(
  level: 'info' | 'warn' | 'error',
  event: string,
  fields: LogFields = {},
): void {
  const line = JSON.stringify({
    level,
    event,
    at: new Date().toISOString(),
    ...fields,
  });
  if (level === 'error') {
    console.error(line);
  } else if (level === 'warn') {
    console.warn(line);
  } else {
    console.log(line);
  }
}

export const log = {
  info: (event: string, fields?: LogFields) => writeLog('info', event, fields),
  warn: (event: string, fields?: LogFields) => writeLog('warn', event, fields),
  error: (event: string, fields?: LogFields) => writeLog('error', event, fields),
};

/**
 * Removes device tokens and other unexpected details from provider error
 * messages before they are stored in the outbox or returned to a caller.
 */
export function sanitizeErrorMessage(
  error: unknown,
  maxLength = 300,
): string {
  const raw = error instanceof Error ? error.message : String(error ?? '');
  const cleaned = raw
    .replace(/[\r\n\t]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  if (!cleaned) return 'Unknown notification error';
  return cleaned.length > maxLength
    ? `${cleaned.slice(0, Math.max(0, maxLength - 1))}…`
    : cleaned;
}
