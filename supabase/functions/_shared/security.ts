/** Constant-time secret comparison for the database-to-function webhook. */

const encoder = new TextEncoder();

export function constantTimeEqual(
  left: string | null | undefined,
  right: string | null | undefined,
): boolean {
  if (!left || !right) return false;

  const leftBytes = encoder.encode(left);
  const rightBytes = encoder.encode(right);
  const length = Math.max(leftBytes.length, rightBytes.length);
  let difference = leftBytes.length ^ rightBytes.length;

  for (let index = 0; index < length; index += 1) {
    difference |= (leftBytes[index] ?? 0) ^ (rightBytes[index] ?? 0);
  }

  return difference === 0;
}

export function hasValidWebhookSecret(
  request: Request,
  expectedSecret: string,
): boolean {
  return constantTimeEqual(
    request.headers.get('x-webhook-secret'),
    expectedSecret,
  );
}
