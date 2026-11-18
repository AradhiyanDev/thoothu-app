/**
 * Service-role database access for the notification dispatcher.
 *
 * Every query here is scoped explicitly. RLS is bypassed by the service role,
 * so the recipient and event identifiers are always checked by the caller.
 */

import {
  createClient,
  type SupabaseClient,
} from 'npm:@supabase/supabase-js@2';

import type { SupabaseServiceConfig } from './env.ts';

export class DatabaseError extends Error {
  constructor(message: string, cause?: unknown) {
    super(message, { cause });
    this.name = 'DatabaseError';
  }
}

export type NotificationKind = 'letter' | 'reply' | 'delivered' | 'opened';
export type NotificationStatus =
  | 'pending'
  | 'processing'
  | 'sent'
  | 'failed'
  | 'skipped';

export interface NotificationEventRecord {
  id: string;
  letter_id: string;
  recipient_id: string;
  kind: NotificationKind;
  status: NotificationStatus;
  attempts: number;
  last_error: string | null;
  created_at: string;
  processed_at: string | null;
}

export interface LetterRecord {
  id: string;
  sender_id: string;
  recipient_id: string;
  reply_to_id: string | null;
  status: string;
  created_at: string;
}

export interface SenderProfile {
  username: string;
  full_name: string | null;
}

export function createServiceClient(
  config: SupabaseServiceConfig,
): SupabaseClient {
  return createClient(config.url, config.serviceRoleKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
      detectSessionInUrl: false,
    },
    global: {
      headers: { 'X-Client-Info': 'thoothu-notification-function' },
    },
  });
}

/** Atomically moves an event to `processing`. Returns null when not claimable. */
export async function claimNotificationEvent(
  client: SupabaseClient,
  eventId: string,
): Promise<NotificationEventRecord | null> {
  const { data, error } = await client.rpc('claim_notification_event', {
    p_event_id: eventId,
  });
  if (error) {
    throw new DatabaseError('Could not claim the notification event.', error);
  }

  const rows = (data ?? []) as NotificationEventRecord[];
  return rows.length > 0 ? rows[0] : null;
}

export async function finishNotificationEvent(
  client: SupabaseClient,
  eventId: string,
  status: 'sent' | 'failed' | 'skipped',
  errorMessage: string | null = null,
): Promise<void> {
  const { error } = await client.rpc('finish_notification_event', {
    p_event_id: eventId,
    p_status: status,
    p_error: errorMessage,
  });
  if (error) {
    throw new DatabaseError(
      'Could not update the notification event status.',
      error,
    );
  }
}

export async function getNotificationEvent(
  client: SupabaseClient,
  eventId: string,
): Promise<NotificationEventRecord | null> {
  const { data, error } = await client
    .from('notification_events')
    .select('*')
    .eq('id', eventId)
    .maybeSingle();
  if (error) {
    throw new DatabaseError('Could not load the notification event.', error);
  }
  return (data as NotificationEventRecord | null) ?? null;
}

export async function getLetter(
  client: SupabaseClient,
  letterId: string,
): Promise<LetterRecord | null> {
  // Deliberately do not select the letter body or title. Notification content
  // must stay privacy-friendly even inside the dispatcher.
  const { data, error } = await client
    .from('letters')
    .select('id, sender_id, recipient_id, reply_to_id, status, created_at')
    .eq('id', letterId)
    .maybeSingle();
  if (error) {
    throw new DatabaseError('Could not load the letter.', error);
  }
  return (data as LetterRecord | null) ?? null;
}

export async function getProfile(
  client: SupabaseClient,
  userId: string,
): Promise<SenderProfile | null> {
  const { data, error } = await client
    .from('profiles')
    .select('username, full_name')
    .eq('id', userId)
    .maybeSingle();
  if (error) {
    throw new DatabaseError('Could not load the profile.', error);
  }
  return (data as SenderProfile | null) ?? null;
}

export async function getSenderProfile(
  client: SupabaseClient,
  senderId: string,
): Promise<SenderProfile | null> {
  return getProfile(client, senderId);
}

/** One user can have several devices; the most recently active are first. */
export async function getDeviceTokens(
  client: SupabaseClient,
  recipientId: string,
): Promise<string[]> {
  const { data, error } = await client
    .from('user_devices')
    .select('fcm_token')
    .eq('user_id', recipientId)
    .order('updated_at', { ascending: false })
    .limit(20);
  if (error) {
    throw new DatabaseError('Could not load the recipient device tokens.', error);
  }

  const rows = (data ?? []) as Array<{ fcm_token: string }>;
  return rows
    .map((row) => row.fcm_token)
    .filter((token): token is string => typeof token === 'string' && token.length > 0);
}

/** Removes tokens FCM reported as permanently invalid. */
export async function removeInvalidDeviceTokens(
  client: SupabaseClient,
  recipientId: string,
  tokens: string[],
): Promise<void> {
  if (tokens.length === 0) return;

  const { error } = await client
    .from('user_devices')
    .delete()
    .eq('user_id', recipientId)
    .in('fcm_token', tokens);
  if (error) {
    throw new DatabaseError(
      'Could not remove invalid device tokens.',
      error,
    );
  }
}

/** Unread notification-history rows, used as the app badge value. */
export async function getNotificationUnreadCount(
  client: SupabaseClient,
  userId: string,
): Promise<number> {
  const { count, error } = await client
    .from('notifications')
    .select('id', { count: 'exact', head: true })
    .eq('user_id', userId)
    .eq('is_read', false);
  if (error) {
    throw new DatabaseError('Could not load the unread notification count.', error);
  }
  return count ?? 0;
}
