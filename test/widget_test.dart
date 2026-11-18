import 'package:flutter_test/flutter_test.dart';
import 'package:thoothu/core/config/app_config.dart';
import 'package:thoothu/features/setup/presentation/config_required_app.dart';

void main() {
  testWidgets('shows setup instructions when configuration is missing', (
    tester,
  ) async {
    await tester.pumpWidget(const ConfigRequiredApp());

    expect(find.text('Configuration needed'), findsOneWidget);
    expect(find.text('SUPABASE_URL'), findsOneWidget);
    expect(find.text('SUPABASE_ANON_KEY'), findsOneWidget);
  });

  test('Supabase configuration is safe for a client build', () {
    if (!AppConfig.isSupabaseConfigured) return;

    final uri = Uri.parse(AppConfig.supabaseUrl);
    expect(uri.hasScheme, isTrue);
    expect(uri.host, isNotEmpty);
    expect(uri.path, isEmpty, reason: 'Use the project URL without /rest/v1.');
    expect(AppConfig.supabaseAnonKey, isNot(contains('service_role')));
    expect(AppConfig.supabaseAnonKey, isNot(contains('secret')));
  });
}
