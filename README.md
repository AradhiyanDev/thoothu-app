# Thoothu

Thoothu ("letter") is a romantic, private one-to-one love-letter app built with
Flutter and Supabase. Release 1 supports authentication, profiles, themed
letters, inbox/sent history, threaded replies, envelope animations and Firebase
Cloud Messaging push notifications.

## Getting started

1. Read `docs/release_1.0.0/SETUP.md`.
2. Apply the Supabase migrations and configure Vault / Edge Function secrets.
3. Run with the required `--dart-define` values.

```sh
flutter pub get
flutter analyze
flutter test
flutter run --dart-define-from-file=config.json
```

## Tests

- Unit/widget tests: `flutter test`
- Integration tests: `flutter test integration_test`
- Database security tests: `supabase/tests/database/letters_rls_test.sql` (pgTAP)

## Architecture

Feature-first Clean Architecture with `data`, `domain` and `presentation` layers.
UI never talks to Supabase directly; cubits call use cases, use cases call
repository contracts, and repository implementations own the data sources.# thoothu-app
# thoothu-app
