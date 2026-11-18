import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/app_theme.dart';
import 'package:thoothu/core/widgets/app_logo.dart';

/// Shown instead of the app when required compile-time configuration is
/// missing. It never invents or displays credentials.
class ConfigRequiredApp extends StatelessWidget {
  const ConfigRequiredApp({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thoothu · Setup required',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: ConfigRequiredPage(message: message),
    );
  }
}

class ConfigRequiredPage extends StatelessWidget {
  const ConfigRequiredPage({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.roseGradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
            children: [
              const Center(child: AppLogo(size: 78)),
              const SizedBox(height: 20),
              const Center(child: AppWordmark()),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.blush,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.settings_suggest_outlined,
                            size: 18,
                            color: AppColors.deepRose,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Configuration needed',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      message ??
                          'Thoothu needs a Supabase project before it can sign '
                              'in or deliver letters.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Verify SUPABASE_URL and SUPABASE_ANON_KEY, then '
                          'restart the app.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      'Required values',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    const _KeyList(keys: ['SUPABASE_URL', 'SUPABASE_ANON_KEY']),
                    const SizedBox(height: 18),
                    Text(
                      'Optional integrations',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    const _KeyList(
                      keys: [
                        'GOOGLE_SERVER_CLIENT_ID',
                        'GOOGLE_IOS_CLIENT_ID',
                        'FIREBASE_API_KEY',
                        'FIREBASE_APP_ID',
                        'FIREBASE_MESSAGING_SENDER_ID',
                        'FIREBASE_PROJECT_ID',
                        'FIREBASE_STORAGE_BUCKET',
                        'FIREBASE_IOS_BUNDLE_ID',
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Run with a local, uncommitted JSON file:',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const SelectableText(
                        'flutter run \\\n'
                        '  --dart-define-from-file=config/dev.json',
                        style: TextStyle(
                          color: AppColors.ivory,
                          fontFamily: 'Menlo',
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'See docs/release_1.0.0/SETUP.md for the full Supabase, '
                      'Google and Firebase setup. Never commit service keys or '
                      'Firebase private credentials.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyList extends StatelessWidget {
  const _KeyList({required this.keys});

  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final key in keys)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              key,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.deepRose,
                fontFamily: 'Menlo',
                fontSize: 10,
              ),
            ),
          ),
      ],
    );
  }
}
