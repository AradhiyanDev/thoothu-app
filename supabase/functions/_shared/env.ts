/**
 * Environment configuration for the notification Edge Functions.
 *
 * Secrets are read at runtime from Supabase Edge Function secrets. They must
 * never be shipped to the Flutter app or committed to the repository.
 */

export class ConfigurationError extends Error {
  readonly missing: string[];

  constructor(message: string, missing: string[] = []) {
    super(message);
    this.name = 'ConfigurationError';
    this.missing = missing;
  }
}

function readEnv(name: string): string | undefined {
  const value = Deno.env.get(name)?.trim();
  return value ? value : undefined;
}

export function loadWebhookSecret(): string {
  const secret = readEnv('THOOTHU_WEBHOOK_SECRET');
  if (!secret) {
    throw new ConfigurationError(
      'The notification webhook secret is not configured.',
      ['THOOTHU_WEBHOOK_SECRET'],
    );
  }
  return secret;
}

export interface SupabaseServiceConfig {
  url: string;
  serviceRoleKey: string;
}

export function loadSupabaseServiceConfig(): SupabaseServiceConfig {
  // These two variables are injected automatically in hosted Supabase Edge
  // Functions. They are also supplied by `supabase functions serve` locally.
  const url = readEnv('SUPABASE_URL');
  const serviceRoleKey = readEnv('SUPABASE_SERVICE_ROLE_KEY');
  const missing: string[] = [];
  if (!url) missing.push('SUPABASE_URL');
  if (!serviceRoleKey) missing.push('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !serviceRoleKey) {
    throw new ConfigurationError(
      'Supabase service access is not configured.',
      missing,
    );
  }
  return { url, serviceRoleKey };
}

export interface FirebaseServiceAccount {
  projectId: string;
  clientEmail: string;
  privateKeyPem: string;
}

export function loadFirebaseServiceAccount(): FirebaseServiceAccount {
  const projectId = readEnv('FIREBASE_PROJECT_ID');
  const clientEmail = readEnv('FIREBASE_CLIENT_EMAIL');
  const rawPrivateKey = readEnv('FIREBASE_PRIVATE_KEY');

  const missing: string[] = [];
  if (!projectId) missing.push('FIREBASE_PROJECT_ID');
  if (!clientEmail) missing.push('FIREBASE_CLIENT_EMAIL');
  if (!rawPrivateKey) missing.push('FIREBASE_PRIVATE_KEY');
  if (!projectId || !clientEmail || !rawPrivateKey) {
    throw new ConfigurationError(
      'Firebase Cloud Messaging credentials are not configured.',
      missing,
    );
  }

  // Secrets are often stored with escaped newlines. Support both forms.
  const privateKeyPem = rawPrivateKey.replace(/\\n/g, '\n').trim();
  if (
    !privateKeyPem.includes('-----BEGIN PRIVATE KEY-----') ||
    !privateKeyPem.includes('-----END PRIVATE KEY-----')
  ) {
    throw new ConfigurationError(
      'FIREBASE_PRIVATE_KEY must be a PKCS#8 PEM private key.',
      ['FIREBASE_PRIVATE_KEY'],
    );
  }

  return { projectId, clientEmail, privateKeyPem };
}
