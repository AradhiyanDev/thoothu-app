import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:thoothu/core/bootstrap/app_bootstrap.dart';
import 'package:thoothu/core/config/app_config.dart';
import 'package:thoothu/features/setup/presentation/config_required_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Thoothu boots and reaches a first screen', (tester) async {
    await AppBootstrap.run();
    await tester.pumpAndSettle(const Duration(seconds: 8));

    if (AppConfig.isSupabaseConfigured) {
      // With real credentials the router lands on either the splash, login or
      // home screen depending on the persisted session.
      expect(find.byType(MaterialApp), findsOneWidget);
    } else {
      expect(find.byType(ConfigRequiredApp), findsOneWidget);
      expect(find.text('Configuration needed'), findsOneWidget);
    }
  });
}