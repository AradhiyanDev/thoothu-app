# Thoothu Release 1.0 Implementation Checklist

## Architecture
- [x] Feature-first Clean Architecture (data / domain / presentation)
- [x] Cubit -> UseCase -> Repository contracts
- [x] GetIt + Injectable dependency injection
- [x] Centralised failures, results and error mapping
- [x] GoRouter with authenticated/unauthenticated redirects
- [x] Reusable widgets and theme system

## Authentication
- [x] Email/password registration and login
- [x] Session persistence through Supabase
- [x] Email OTP verification
- [x] Google Sign-In hook (platform credentials required)
- [x] Forgot and reset password with deep link
- [x] Logout with device-token cleanup

## Profile
- [x] Profile creation after registration
- [x] Unique username with availability check
- [x] Full name, avatar upload, edit profile
- [x] Username search excluding the current user
- [x] Public profile view
- [x] Letter statistics on profile

## Home
- [x] Personalised greeting
- [x] Quick write action
- [x] Recently sent and received letters
- [x] Unread count and banner
- [x] Empty and loading states

## Letters
- [x] Recipient selection by username
- [x] Title, content and theme validation
- [x] Four letter themes
- [x] Preview before sending
- [x] Confirmation dialog and duplicate-submission guard
- [x] Paginated inbox and sent lists
- [x] Envelope-opening animation
- [x] Read tracking through RPC
- [x] Threaded replies with turn enforcement

## Push notifications
- [x] Firebase initialisation from runtime config
- [x] Permission request and token registration
- [x] Token refresh handling
- [x] Multiple devices per user
- [x] Privacy-friendly notification copy
- [x] Edge Functions with FCM HTTP v1
- [x] Transactional outbox with retry/claim/finish RPCs

## Backend
- [x] SQL migrations for profiles, letters, devices, notification events
- [x] RLS policies and indexes
- [x] Reply and read-state triggers
- [x] Avatar storage bucket and policies
- [x] pgTAP security test suite

## Quality
- [x] `flutter analyze` clean
- [x] Unit and widget tests passing
- [x] Android debug build successful
- [ ] iOS build (blocked by local toolchain / Swift Package conflict; see SETUP.md)
- [ ] Supabase migrations executed against a real project
- [ ] pgTAP security suite executed
- [ ] Push delivery verified end to end