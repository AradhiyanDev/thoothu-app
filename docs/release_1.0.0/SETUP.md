# Thoothu Release 1.0 Setup Guide

This guide explains how to configure the Supabase backend, Firebase push
notifications, Google Sign-In and platform projects for the Thoothu Flutter app.
No secrets are committed to the repository. Values are supplied either through
Supabase Vault / Edge Function secrets or `--dart-define` at build time.

## 1. Prerequisites

- Flutter 3.44+ / Dart 3.12+
- A Supabase project
- A Firebase project with Cloud Messaging enabled
- Google Cloud OAuth credentials for Google Sign-In
- (Optional but recommended) Supabase CLI and Docker for local migration tests

## 2. Supabase project

1. Create a Supabase project.
2. Copy the project URL and the **publishable / anon** key. Never use the
   service role key in Flutter.
3. Apply every migration in `supabase/migrations/` in filename order:
   ```sh
   supabase db push
   ```
   or run each SQL file through the Supabase SQL editor.
4. Apply the storage bucket and RLS policies (included in the migrations).
5. In Authentication -> URL Configuration, add the redirect URL:
   ```
   thoothu://reset-password
   ```
6. Enable the Email provider and, if desired, Google OAuth.
7. Set the email OTP template to a six-digit code for sign-up verification.

## 3. Supabase Vault secrets (notification dispatch)

The database trigger calls the Edge Functions through `pg_net`. Store these in
Supabase Vault:

- `thoothu_send_letter_url` = `https://<project-ref>.supabase.co/functions/v1/send-letter-notification`
- `thoothu_send_reply_url` = `https://<project-ref>.supabase.co/functions/v1/send-reply-notification`
- `thoothu_webhook_secret` = a long random string shared with the functions

If these are absent the letter is still saved; notification events stay
`pending` and can be replayed later with `private.dispatch_pending_notifications`.

## 4. Edge Functions

Set the following secrets on the Supabase project:

```sh
supabase secrets set \
  FIREBASE_PROJECT_ID=... \
  FIREBASE_CLIENT_EMAIL=... \
  FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----" \
  THOOTHU_WEBHOOK_SECRET=...
```

Hosted Supabase injects `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`
automatically.

Deploy both functions:

```sh
supabase functions deploy send-letter-notification --no-verify-jwt
supabase functions deploy send-reply-notification --no-verify-jwt
```

`verify_jwt = false` is intentional: the caller is the database trigger, not an
app user. The functions validate the shared `x-webhook-secret` instead.

## 5. Firebase (FCM)

1. Create a Firebase project and register the Android and iOS apps.
2. Download `google-services.json` / `GoogleService-Info.plist` only if you want
   native Firebase auto-initialisation. Thoothu can also be configured at
   runtime through `--dart-define`, which is the recommended approach for this
   repository.
3. Create a Firebase service account and grant it the
   `Firebase Cloud Messaging API (V1)` role.
4. Provide the service account values as Edge Function secrets (see section 4).
5. Enable APNs in Firebase for iOS push delivery.

## 6. Google Sign-In

1. Create an OAuth 2.0 Web client ID and put it in
   `GOOGLE_SERVER_CLIENT_ID`.
2. For iOS, create a separate iOS OAuth client ID and put it in
   `GOOGLE_IOS_CLIENT_ID`.
3. Add the reversed iOS client ID as a URL scheme in
   `ios/Runner/Info.plist` (`CFBundleURLSchemes`) when the iOS client exists.

## 7. Flutter configuration

Run the app with the required values:

```sh
flutter run \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<publishable-key> \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id> \
  --dart-define=GOOGLE_IOS_CLIENT_ID=<ios-client-id> \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=... \
  --dart-define=FIREBASE_STORAGE_BUCKET=... \
  --dart-define=FIREBASE_IOS_BUNDLE_ID=com.thoothu.app
```

A `--dart-define-from-file` JSON file works as well.

## 8. Android

- Package name / namespace: `com.thoothu.app`
- Permissions already declared: `INTERNET`, `POST_NOTIFICATIONS`
- Deep link scheme: `thoothu://reset-password`
- Release signing must be replaced before publishing; the template uses the
  debug key.

## 9. iOS

- Bundle identifier: `com.thoothu.app`
- URL scheme: `thoothu`
- Push capability and `aps-environment` entitlement are configured.
- Replace `DEVELOPMENT_TEAM` and add the reversed Google client ID URL scheme
  before release.

## 10. Running tests

```sh
flutter analyze
flutter test
```

Database security tests live in `supabase/tests/database/letters_rls_test.sql`
and require pgTAP plus a running Supabase instance. Integration tests live in
`integration_test/` and require a configured Supabase project.