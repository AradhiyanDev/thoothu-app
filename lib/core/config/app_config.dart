import 'package:firebase_core/firebase_core.dart';

/// Compile-time configuration.
///
/// Values are supplied with `--dart-define` (or a `--dart-define-from-file`
/// JSON file). No secrets are committed to the repository. The Supabase anon
/// key is safe to ship in the client; the service role key must never be used
/// in Flutter.
abstract final class AppConfig {
  static const appName = 'Thoothu';
  static const appTagline = 'Say it with a letter';

  // Supabase credentials (embedded - safe to commit to repo since it's the anon key)
  static const supabaseUrl = 'https://arzirifadwivtprzgnsu.supabase.co';
  static const supabaseAnonKey =
      'sb_publishable_ro4j_kjcmt5a4_VDIjBKsw_e5B1DgUm';

  // Auth deep links. Both must also be allowlisted in Supabase under
  // Authentication → URL Configuration → Redirect URLs.
  static const authCallbackUrl = 'thoothu://auth-callback';
  static const passwordResetRedirectUrl = 'thoothu://reset-password';

  // Google Sign-In web client ID (for Supabase auth)
  static const googleServerClientId =
      '616821476674-a7l64gvppfb3gj89nob06jn4batblogt.apps.googleusercontent.com';

  // iOS OAuth client ID (not needed for now - iOS disabled)
  static const googleIosClientId = '';

  // Firebase credentials (from android/app/google-services.json)
  static const firebaseApiKey = 'AIzaSyCxpzjuNj-PptMOnEgK4BOSLepH-n0YoHw';
  static const firebaseAppId = '1:272719452785:android:513cc309cde0bef85759d0';
  static const firebaseMessagingSenderId = '272719452785';
  static const firebaseProjectId = 'thoothu';
  static const firebaseStorageBucket = 'thoothu.firebasestorage.app';

  static const pageSize = 20;

  static bool get isSupabaseConfigured {
    final uri = Uri.tryParse(supabaseUrl);
    return uri != null &&
        uri.hasScheme &&
        uri.host.isNotEmpty &&
        supabaseAnonKey.isNotEmpty;
  }

  static bool get isGoogleSignInConfigured => googleServerClientId.isNotEmpty;

  static bool get isFirebaseConfigured =>
      firebaseApiKey.isNotEmpty &&
      firebaseAppId.isNotEmpty &&
      firebaseMessagingSenderId.isNotEmpty &&
      firebaseProjectId.isNotEmpty;

  /// Firebase options are built at runtime so that no environment-specific
  /// generated file has to be committed.
  static FirebaseOptions? get firebaseOptions {
    if (!isFirebaseConfigured) return null;
    return FirebaseOptions(
      apiKey: firebaseApiKey,
      appId: firebaseAppId,
      messagingSenderId: firebaseMessagingSenderId,
      projectId: firebaseProjectId,
      storageBucket: firebaseStorageBucket.isEmpty
          ? null
          : firebaseStorageBucket,
      iosBundleId: '', // iOS not configured for now
    );
  }
}
