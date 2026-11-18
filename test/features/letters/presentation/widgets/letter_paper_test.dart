import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thoothu/core/theme/app_theme.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_paper.dart';

void main() {
  testWidgets('renders the title, body and sender of a letter', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: LetterPaper(
              title: 'To my dearest',
              content: 'Dear love, these words are for you.',
              theme: LetterThemes.romantic,
              senderName: 'Ada',
              recipientName: 'Grace',
              date: null,
            ),
          ),
        ),
      ),
    );

    expect(find.text('To my dearest'), findsOneWidget);
    expect(find.text('Dear love, these words are for you.'), findsOneWidget);
    expect(find.textContaining('Ada'), findsWidgets);
    expect(find.textContaining('Grace'), findsOneWidget);
  });
}
