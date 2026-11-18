import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thoothu/app.dart';
import 'package:thoothu/core/config/app_config.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/notifications/domain/services/push_notification_gateway.dart';
import 'package:thoothu/features/setup/presentation/config_required_app.dart';

/// Starts the app in the correct order:
/// platform bindings → Google Sign-In → Supabase → dependency injection → session → Firebase.
abstract final class AppBootstrap {
  static Future<void> run() async {
    WidgetsFlutterBinding.ensureInitialized();

    if (!AppConfig.isSupabaseConfigured) {
      runApp(const ConfigRequiredApp());
      return;
    }

    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
        debug: false,
        authOptions: FlutterAuthClientOptions(
          // PKCE is required so confirmation and recovery links can be
          // exchanged for a session from any app lifecycle state.
          authFlowType: AuthFlowType.pkce,
          persistSession: true,
          detectSessionInUri: true,
          detectSessionInUriPredicate: _isAuthDeepLink,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Supabase could not be initialised: $error\n$stackTrace');
      runApp(
        const ConfigRequiredApp(
          message:
              'Supabase could not be initialised with the supplied URL and '
              'anonymous key. Check the values passed with --dart-define.',
        ),
      );
      return;
    }

    await configureDependencies();

    // Initialise the native Google Sign-In client once during startup.
    // This must be done before any Google Sign-In flow starts. The server
    // client ID is required on Android for the native sign-in flow.
    await _initializeGoogleSignIn();

    // Subscribe before Firebase and the widget tree start so a cold-start
    // password recovery event is not missed while push setup runs.
    unawaited(getIt<SessionCubit>().start());

    await _initialiseFirebase();

    // Firebase is optional in development. When it is configured the push
    // service registers listeners and catches its own platform errors.
    if (AppConfig.isFirebaseConfigured) {
      await getIt<PushNotificationGateway>().initialize();
    }

    runApp(const ThoothuApp());
  }

  /// Initialise the native Google Sign-In client.
  static Future<void> _initializeGoogleSignIn() async {
    final googleSignIn = getIt<GoogleSignIn>();
    // The server client ID is used as the serverClientId for the native
    // Google Sign-In flow (needed on Android for OAuth client setup).
    // This mirrors the value used by Supabase for web OAuth.
    if (AppConfig.isGoogleSignInConfigured) {
      await googleSignIn.initialize(
        serverClientId: AppConfig.googleServerClientId,
      );
    }
  }

  /// Only links issued by Supabase for this app are exchanged for sessions.
  static bool _isAuthDeepLink(Uri uri) {
    return uri.scheme == 'thoothu' &&
        (uri.host == 'auth-callback' || uri.host == 'reset-password');
  }

  static Future<void> _initialiseFirebase() async {
    if (!AppConfig.isFirebaseConfigured) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: AppConfig.firebaseOptions);
      }
    } catch (error, stackTrace) {
      debugPrint(
        'Firebase could not be initialised. Continuing without push: '
        '$error\n$stackTrace',
      );
    }
  }
}
