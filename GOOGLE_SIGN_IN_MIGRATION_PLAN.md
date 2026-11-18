# THOODHU – Native Google Sign-In Migration Plan

## Overview
Replace browser-based `SignInWithOAuth(OAuthProvider.google)` with native `google_sign_in` package + `Supabase.signInWithIdToken()` for both Android and iOS.

## Current State
- **Package**: `google_sign_in: ^7.2.0`
- **Current flow**: `SignInWithGoogle()` → `await _auth.signInWithOAuth(OAuthProvider.google, redirectTo: AppConfig.authCallbackUrl)`
- **Issue**: Opens external browser/web page for account selection
- **Target**: Native Google Account Selection UI within the app

## Required Package Versions
- `google_sign_in: ^7.2.0` (current, API compatible)
- `supabase_flutter`: Latest compatible version

## Android Configuration

### 1. Update `android/app/google-services.json`
Add OAuth client entries for both debug and release:

```json
"oauth_client": [
  {
    "client_id": "616821476674-a7l64gvppfb3gj89nob06jn4batblogt.apps.googleusercontent.com",
    "client_type": 3,
    "android_info": {
      "package_name": "com.thoothu.app",
      "certificate": {
        "sha1": "DEBUG_SHA1_FINGERPRINT"
      }
    }
  },
  {
    "client_id": "RELEASE_CLIENT_ID",
    "client_type": 3,
    "android_info": {
      "package_name": "com.thoothu.app",
      "certificate": {
        "sha1": "RELEASE_SHA1_FINGERPRINT"
      }
    }
  }
]
```

### 2. Configure SHA-1 Fingerprints
- **Debug**: `./gradlew signingReport` or use `keytool -list -v -alias androiddebugkey -keystore ~/.android/debug.keystore`
- **Release**: Generate from release keystore

### 3. Keep Package Name
- `com.thoothu.app` (already configured in google-services.json)

### 4. Configure Web Client ID
- Set as `serverClientId` in `GoogleSignInOptions` 
- Matches the client ID in google-services.json

### 4. Add to `AppConfig`
```dart
static const googleServerClientId = '616821476674-a7l64gvppfb3gj89nob06jn4batblogt.apps.googleusercontent.com';
```

### 5. Update `AndroidManifest.xml` (if needed)
Ensure the activity has proper intent filters - this is usually handled automatically by google-services.json.

## iOS Configuration

### 1. Update `ios/Runner/Info.plist`
Add URL schemes and configure Google Sign-In:

```xml
<key>CFBundleURLTypes</key>
<array>
  <!-- Password reset URL type -->
  <dict>
    <key>CFBundleURLName</key>
    <string>app.thoothu.password-reset</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>thoothu</string>
    </array>
  </dict>
  <!-- Google Sign-In URL type -->
  <dict>
    <key>CFBundleURLName</key>
    <string>app.thoothu.google-signin</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>thoothu</string>
    </array>
  </dict>
</array>
```

### 2. Configure URL Schemes in `AppDelegate.swift`
```swift
@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:
  ) -> Bool {
    // Handle Google Sign-In URL
    return GIDSignIn.sharedInstance.handle(url)
  }
  
  // OR for newer versions:
  // return GIDSignIn.sharedInstance.handle(url,
  //   presenting: rootViewController)
}
```

### 3. Configure Google Sign-In in `AppDelegate`
```swift
func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
  GeneratedPluginRegistrant.register(with: self)
  
  // Configure Google Sign-In
  GIDSignIn.sharedInstance.clientID = FirebaseApp.app()?.options.clientID
  
  // Add the custom URL scheme
  // This is typically already in Info.plist
  
  return true
}
```

### 4. Add to `AppConfig` (if needed for server client ID)
```dart
// No iOS client ID needed since iOS uses native Sign-In
```

## Supabase Configuration

### 1. Keep Google Provider Enabled
- Dashboard → Authentication → Providers → Google: Enabled

### 2. Configure Web Client ID
- Same as Android: `616821476674-a7l64gvppfb3gj89nob06jn4batblogt.apps.googleusercontent.com`

### 3. Configure iOS Nonce (if required)
- Follow Supabase docs for native Sign-In nonce configuration

### 4. Use `signInWithIdToken()` for Native Mobile
- This is the key change from browser-based OAuth

## Architecture Changes

### Current Flow
```
Login Button
  → LoginCubit.signInWithGoogle()
  → AuthRepository.signInWithGoogle()
  → AuthRepositoryImpl.signInWithGoogle()
  → AuthRemoteDataSource.signInWithGoogle()
    → _auth.signInWithOAuth(OAuthProvider.google, redirectTo: callbackUrl)
    → Opens browser → User selects account → Returns to app via callback
    → Supabase session created
    → SessionCubit listens to auth changes
    → Navigator.pushNamed('/home') or '/verify-email'
```

### New Flow
```
Login Button
  → LoginCubit.signInWithGoogle()
  → AuthRepository.signInWithGoogle()
  → AuthRepositoryImpl.signInWithGoogle()
  → AuthRemoteDataSource.signInWithGoogle()
    → GoogleSignIn.signIn() → Opens native account selection
    → user.authentication → Gets idToken + accessToken
    → Supabase.auth.signInWithIdToken(
        idToken: idToken,
        accessToken: accessToken,
      )
    → Supabase session created
    → SessionCubit listens to auth changes (unchanged)
    → Navigator.pushNamed('/home') or '/verify-email'
```

### Key Components to Modify

1. **`lib/features/auth/data/datasources/auth_remote_data_source.dart`**
   - Replace `signInWithGoogle()` implementation
   - Add `initializeGoogleSignIn()` method
   - Handle `GoogleSignInAuthentication`

2. **`lib/features/auth/domain/repositories/auth_repository.dart`**
   - May need to update `signInWithGoogle()` signature

3. **`lib/features/auth/domain/usecases/auth_usecases.dart`**
   - Update `SignInWithGoogle` use case

4. **`lib/core/di/app_module.dart`**
   - Ensure `GoogleSignIn.instance` is properly initialized

5. **`lib/features/auth/presentation/cubit/login_cubit.dart`**
   - Update `signInWithGoogle()` method

6. **`lib/features/auth/presentation/cubit/register_cubit.dart`**
   - Update `signInWithGoogle()` method

7. **`lib/features/auth/presentation/pages/login_page.dart`**
   - Updated to use new flow

8. **`lib/features/auth/presentation/pages/register_page.dart`**
   - Updated to use new flow

9. **iOS: `ios/Runner/Info.plist`**
   - Add Google Sign-In URL types

10. **iOS: `ios/Runner/AppDelegate.swift`** (or `AppDelegate.m`)
    - Add GIDSignIn handling

11. **Android: `android/app/build.gradle`**
    - Add necessary dependencies

12. **Android: `android/app/google-services.json`**
    - Add OAuth client entries

## Implementation Steps

### Step 1: Initialize GoogleSignIn at App Startup
Add to `lib/main.dart` or `lib/core/app_init.dart`:
```dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final googleSignIn = GoogleSignIn();
  // Configure with server client ID
  GoogleSignIn scIn = GoogleSignIn(
    serverClientId: AppConfig.googleServerClientId,
    // Optional: Optional scopes
    // scopes: [...],
  );
  runApp(const MyApp());
}
```

### Step 2: Update `signInWithGoogle()` Implementation
```dart
Future<void> signInWithGoogle() async {
  // Prevent duplicate requests
  // (optional: check if already signed in)
  
  try {
    // Trigger native Google account selection
    final googleUser = await GoogleSignIn().signIn();
    
    if (googleUser == null) {
      // User cancelled
      return;
    }
    
    // Get authentication details
    final googleAuth = googleUser.authentication;
    
    if (googleAuth.idToken == null) {
      throw const AuthFailure('Failed to get Google ID token.');
    }
    
    // Authenticate with Supabase using idToken
    await Supabase.auth.signInWithIdToken(
      idToken: googleAuth.idToken!,
      accessToken: googleAuth.accessToken,
    );
    
    // SessionCubit will listen to auth changes and navigate accordingly
  } on GoogleSignInException error {
    if (error.code == GoogleSignInExceptionCode.canceled) {
      // User cancelled - do nothing or show message
    } else {
      throw AuthFailure(error.description ?? 'Google sign-in failed.');
    }
  } catch (e) {
    throw AuthFailure('Google sign-in could not be completed.');
  }
}
```

### Step 3: Update Error Handling
The `ErrorMapper` already handles `GoogleSignInException` - ensure the new code throws appropriate exceptions.

### Step 4: Test All Scenarios
1. First-time Google login
2. Existing Google account login
3. Multiple Google accounts on device
4. Cancel account selection
5. Network failure
6. Existing Supabase account
7. New Supabase account
8. Profile incomplete
9. Profile completed
10. Logout and login again

## Important Notes

1. **Do not use `signInWithOAuth()`** for native mobile Google buttons
2. **Do open native Google account selection** via `GoogleSignIn().signIn()`
3. **Preserve email/password registration** - unchanged
4. **Preserve email confirmation** - unchanged
5. **Preserve password recovery** - unchanged
6. **Do NOT use email domain detection** to identify Google users
7. **Preserve existing profile completion logic** - unchanged
8. **Handle user cancellation** gracefully
9. **Prevent duplicate Google sign-in requests** (optional: check `isSignedIn()`)
10. **Keep web OAuth** if web support is required (use separate code path)

## Testing Checklist

- [ ] First-time Google login (new user)
- [ ] Existing Google account login (existing user)
- [ ] Multiple Google accounts on device (selector UI)
- [ ] Cancel account selection (goes back to app)
- [ ] Network failure during sign-in
- [ ] Existing Supabase account + Google connect
- [ ] New Supabase account via Google
- [ ] Profile incomplete after Google login
- [ ] Profile completed after onboarding
- [ ] Logout and login again with same Google account
- [ ] Logout and login with different Google account

## Files to Modify

### Dart Files
1. `lib/core/di/app_module.dart` - GoogleSignIn instance
2. `lib/core/config/app_config.dart` - Keep server client ID
3. `lib/features/auth/data/datasources/auth_remote_data_source.dart` - Main changes
4. `lib/features/auth/domain/repositories/auth_repository.dart` - If needed
5. `lib/features/auth/domain/usecases/auth_usecases.dart` - If needed
6. `lib/features/auth/presentation/cubit/login_cubit.dart` - Updated method
7. `lib/features/auth/presentation/cubit/register_cubit.dart` - Updated method
8. `lib/features/auth/presentation/pages/login_page.dart` - Updated UI flow
9. `lib/features/auth/presentation/pages/register_page.dart` - Updated UI flow

### iOS Files
10. `ios/Runner/Info.plist` - Add URL types
11. `ios/Runner/AppDelegate.swift` - Add GIDSignIn handling

### Android Files
12. `android/app/google-services.json` - Add OAuth client entries
13. `android/app/build.gradle` - If dependencies needed

## Migration Checklist

- [ ] Add `google_sign_in` package (already: ^7.2.0)
- [ ] Configure Android OAuth client in google-services.json
- [ ] Configure iOS URL schemes in Info.plist
- [ ] Add server client ID to `AppConfig.googleServerClientId`
- [ ] Update `AuthRemoteDataSource.signInWithGoogle()` to use native flow
- [ ] Update `LoginCubit.signInWithGoogle()` 
- [ ] Update `RegisterCubit.signInWithGoogle()`
- [ ] Update `LoginPage` and `RegisterPage` widgets
- [ ] Test all 10 scenarios
- [ ] Run `flutter analyze` and `flutter test`
- [ ] Build and test on real Android device
- [ ] Build and test on real iOS device

## Senior Engineer Notes

1. The `google_sign_in` package v7.2.0 API is relatively stable. The key method is `signIn()` which opens the native account selector.

2. `SignInWithIdToken()` is Supabase's recommended method for native mobile Google auth. It takes the ID token from Google and creates a Supabase session.

3. The `accessToken` from Google Sign-In may be null in some cases - handle gracefully.

4. Always check `googleUser != null` after `signIn()` - user may cancel.

5. The `GoogleSignInException` handling is already in `ErrorMapper` - ensure new code throws this or appropriate exceptions.

6. Consider adding `forceRefresh: false` or similar options to `signIn()` to prevent unnecessary re-authentication.

7. For iOS, the `GIDSignIn` integration may require additional setup. Supabase docs should be followed for nonce configuration.

8. The existing `SessionCubit` listener does NOT need to change - it listens to Supabase auth changes, which will still work the same way after sign-in.

9. Web support (if required) would need a separate code path using `signInWithOAuth()`, but the mobile button should use native flow.

10. Always test on real devices - emulators may have limited Google Sign-In support.