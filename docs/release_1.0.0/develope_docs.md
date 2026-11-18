# Project: Love Letter – Flutter Mobile Application

## 1. Project Overview

Develop a production-ready Love Letter mobile application using Flutter and Supabase.

The application's primary purpose is to allow users to write personal love letters and send them privately to other registered users.

The receiver should be able to receive a push notification, open a beautifully animated envelope, read the letter and reply.

The application must support Android and iOS.

Do not build a custom Node.js, Laravel or Spring Boot backend. Use Supabase as the backend infrastructure.

## 2. Technology Stack

### Frontend
- Flutter (latest stable compatible version)
- Dart
- flutter_bloc / Cubit
- Clean Architecture
- Repository Pattern
- GoRouter
- GetIt + Injectable
- Freezed / Equatable
- Dio (only when external HTTP requests are required)

### Backend
- Supabase Authentication
- Supabase PostgreSQL
- Supabase Storage
- Supabase Realtime
- Supabase Edge Functions
- PostgreSQL Row Level Security (RLS)

### Push Notifications
- Firebase Core
- Firebase Cloud Messaging (FCM)
- Flutter Local Notifications
- Supabase Edge Functions for triggering push notifications
- Firebase HTTP v1 API for notification delivery

## 3. Architecture Requirements

Follow Feature-First Clean Architecture.

Each feature must have three layers:

### Data Layer
- Data sources
- Models
- Repository implementations

### Domain Layer
- Entities
- Repository contracts
- Use cases

### Presentation Layer
- Pages
- Widgets
- Cubit / Bloc
- States

Architecture rules:

1. UI must never directly communicate with Supabase.
2. Cubit must communicate through UseCases.
3. UseCases must communicate through repository interfaces.
4. Repository implementations must handle data sources.
5. Keep business logic outside UI widgets.
6. Use dependency injection.
7. Implement centralized error handling.
8. Use reusable UI components.
9. Avoid unnecessary code duplication.
10. Follow SOLID principles.

## 4. Release 1 Features

### A. Authentication

Implement:
- User registration.
- Email and password login.
- Email OTP verification if supported by the selected Supabase Auth configuration.
- Google Sign-In.
- Logout.
- Session persistence.
- Forgot password.
- Authentication state management.

### B. User Profile

Implement:
- Create user profile after registration.
- Unique username.
- Full name.
- Profile picture.
- Edit profile.
- Search users by username.
- View basic public profile details.

Prevent duplicate usernames.

### C. Home Screen

Design a beautiful romantic home screen.

Include:
- Personalized welcome message.
- Quick action to write a letter.
- Recently sent letters.
- Recently received letters.
- Unread letter count.
- Beautiful empty states.

### D. Write Love Letter

Users should be able to:

1. Search and select a registered recipient using username.
2. Enter letter title.
3. Write letter content.
4. Select a letter theme.
5. Preview the letter.
6. Send the letter.

Letter themes:
- Classic paper.
- Romantic pink.
- Vintage.
- Minimal white.

Requirements:
- Validate recipient.
- Prevent sending letters to oneself.
- Validate title and content.
- Show confirmation before sending.
- Display success and error states.
- Prevent duplicate submissions.

### E. Receive Love Letters

Implement an inbox screen.

Display:
- Sender name.
- Letter title.
- Received date.
- Read / unread status.
- Unopened envelope design.

When the user opens a letter:
- Show an envelope-opening animation.
- Display the letter paper.
- Render title and content beautifully.
- Mark the letter as read.
- Provide a reply action.

### F. Sent Letters

Implement:
- List of sent letters.
- Recipient information.
- Sent date.
- Letter details.
- Read status where available.

### G. Reply to Letters

Implement:
- Reply to received letters.
- Link replies to their original letters.
- Show original letter and replies in chronological order.
- Display sender and receiver information.

### H. User Profile

Display:
- Profile picture.
- Full name.
- Username.
- Total letters sent.
- Total letters received.
- Edit profile.
- Logout.

### I. Push Notifications

Integrate Firebase Cloud Messaging with Supabase Edge Functions.

Notification events:

1. New letter received.
2. Letter reply received.

Implementation requirements:

- Request notification permissions.
- Initialize Firebase.
- Generate and register FCM device tokens.
- Support Android and iOS.
- Handle token refresh.
- Support multiple devices per user.
- Store tokens in Supabase.
- Trigger notification after successful letter creation.
- Send notifications through Firebase HTTP v1 API.
- Handle foreground notifications.
- Handle background notifications.
- Handle notification tap when the application is terminated.
- Navigate to the corresponding letter.
- Handle invalid or expired device tokens.
- Never expose Firebase service credentials in Flutter.
- Never expose Supabase service role keys in Flutter.

Keep notification content privacy-friendly. Do not include the actual letter content in lock-screen notifications.

### J. Bottom Navigation

Implement four primary tabs:

1. Home
2. Inbox
3. Sent
4. Profile

Use GoRouter for navigation.

## 5. Supabase Database Design

Create SQL migrations for the following tables.

### profiles

- id UUID PRIMARY KEY REFERENCES auth.users(id)
- username TEXT UNIQUE NOT NULL
- full_name TEXT
- avatar_url TEXT
- created_at TIMESTAMPTZ
- updated_at TIMESTAMPTZ

### letters

- id UUID PRIMARY KEY
- sender_id UUID REFERENCES profiles(id)
- recipient_id UUID REFERENCES profiles(id)
- title TEXT NOT NULL
- content TEXT NOT NULL
- theme_id TEXT
- is_read BOOLEAN DEFAULT FALSE
- reply_to_id UUID REFERENCES letters(id)
- created_at TIMESTAMPTZ
- updated_at TIMESTAMPTZ

### user_devices

- id UUID PRIMARY KEY
- user_id UUID REFERENCES profiles(id)
- fcm_token TEXT NOT NULL
- platform TEXT
- created_at TIMESTAMPTZ
- updated_at TIMESTAMPTZ

Add appropriate indexes, unique constraints, foreign keys and database constraints.

Implement RLS policies for every exposed table.

Security requirements:
- Users can only access letters where they are the sender or recipient.
- Only authenticated users can create letters.
- Sender identity must match auth.uid().
- Only recipients can mark received letters as read.
- Only the owner can manage their profile.
- Users must not access other users' device tokens.
- Validate reply permissions against the original letter.
- Prevent unauthorized updates and deletions.

Do not rely only on Flutter-side validation. Enforce critical rules at the database level.

## 6. Supabase Edge Functions

Create Edge Functions for:

1. send-letter-notification
2. send-reply-notification

Responsibilities:
- Validate authenticated user context.
- Verify the letter and recipient.
- Retrieve recipient device tokens securely.
- Send FCM HTTP v1 notifications.
- Handle Firebase errors.
- Clean up invalid tokens.
- Return structured responses.

Use Supabase Edge Function secrets for Firebase credentials.

Prefer database-triggered or reliable server-side notification dispatch after successful letter insertion so notifications cannot be triggered for unsaved letters.

Prevent unauthorized direct invocation and duplicate notification delivery.

## 7. UI / UX Design Requirements

Design direction: Romantic, elegant, minimal and premium.

Visual style:
- Soft pastel pink.
- Warm cream.
- White backgrounds.
- Subtle shadows.
- Elegant typography.
- Rounded cards.
- Beautiful letter paper.
- Envelope illustrations.
- Smooth transitions.

The application should feel like receiving a physical handwritten love letter.

Prioritize:
- Excellent readability.
- Smooth animations.
- Responsive layouts.
- Consistent spacing.
- Loading states.
- Empty states.
- Error states.
- Confirmation dialogs.

Avoid an overcrowded interface.

## 8. Suggested Folder Structure

lib/
  core/
    config/
    constants/
    di/
    error/
    router/
    theme/
    utils/
    widgets/

  features/
    auth/
      data/
      domain/
      presentation/

    profile/
      data/
      domain/
      presentation/

    home/
      data/
      domain/
      presentation/

    letters/
      data/
      domain/
      presentation/

    notifications/
      data/
      domain/
      presentation/

  main.dart

supabase/
  migrations/
  functions/
    send-letter-notification/
    send-reply-notification/

## 9. Development Standards

- Use null safety.
- Write maintainable and reusable code.
- Use meaningful naming conventions.
- Follow Flutter performance best practices.
- Avoid large monolithic widgets.
- Keep Cubits focused on their business features.
- Implement pagination for inbox and sent letters.
- Avoid unnecessary database queries.
- Use proper error handling.
- Add unit tests for use cases and repositories.
- Add widget tests for critical screens.
- Add integration tests for authentication and letter delivery.
- Add database security tests.
- Ensure Android and iOS compatibility.

## 10. Implementation Workflow

Do not implement everything in one step.

Follow this sequence:

Phase 1: Project analysis and architecture setup.

Phase 2: Supabase configuration and database migrations.

Phase 3: Authentication and profile management.

Phase 4: Home screen and navigation.

Phase 5: Letter creation and preview.

Phase 6: Inbox and sent letters.

Phase 7: Letter reading and reply functionality.

Phase 8: Firebase Push Notifications and Edge Functions.

Phase 9: Security testing, performance optimization and bug fixing.

Phase 10: Android and iOS production preparation.

After completing each phase:
- Run flutter analyze.
- Run relevant tests.
- Fix all errors.
- Verify the implementation.
- Document completed work.
- Continue to the next phase only after validation.

## 11. Important Instructions

Before writing code:

1. Inspect the existing project structure.
2. Check the installed Flutter and Dart versions.
3. Review existing dependencies.
4. Identify existing implementations.
5. Do not overwrite working code unnecessarily.
6. Prepare an implementation plan.
7. Identify missing Supabase and Firebase configuration.

Do not invent credentials or configuration values.

If external configuration is required, provide exact setup instructions and continue with the remaining independent work.

Do not use mock data as the final implementation.

Do not claim a feature is completed unless it is implemented and tested.

## Expected Deliverable

A production-ready Flutter Love Letter application, Release 1, with:

- Secure authentication.
- User profiles.
- Username-based recipient search.
- Private one-to-one love letters.
- Letter themes and preview.
- Inbox and sent history.
- Letter reading animation.
- Reply functionality.
- Firebase push notifications.
- Supabase database and RLS security.
- Clean Architecture and BLoC.

Start by analyzing the project and preparing the implementation plan. Then implement the application phase by phase.