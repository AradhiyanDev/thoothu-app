import 'package:flutter_test/flutter_test.dart';
import 'package:thoothu/core/theme/letter_themes.dart';
import 'package:thoothu/features/letters/presentation/cubit/compose_letter_cubit.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';

void main() {
  final recipient = UserProfile(
    id: 'recipient-1',
    username: 'ada',
    fullName: 'Ada Lovelace',
    avatarUrl: null,
    createdAt: null,
    updatedAt: null,
  );

  test('buildDraft requires a recipient', () async {
    final cubit = ComposeLetterCubit();

    expect(cubit.buildDraft(), isNull);
    expect(cubit.state.errorMessage, 'Choose someone to write to.');
    await cubit.close();
  });

  test('buildDraft validates the title and content', () async {
    final cubit = ComposeLetterCubit()..setRecipient(recipient);

    expect(cubit.buildDraft(), isNull);
    expect(cubit.state.errorMessage, 'Give your letter a title.');

    cubit.setTitle('A letter');
    expect(cubit.buildDraft(), isNull);
    expect(cubit.state.errorMessage, 'Your letter is still empty.');

    await cubit.close();
  });

  test('buildDraft trims fields and keeps the selected theme', () async {
    final cubit = ComposeLetterCubit()
      ..setRecipient(recipient)
      ..setTitle('  A letter  ')
      ..setContent('  Dear Ada,  ')
      ..setTheme('vintage');

    final draft = cubit.buildDraft();

    expect(draft, isNotNull);
    expect(draft!.recipientId, 'recipient-1');
    expect(draft.recipientDisplayName, 'Ada Lovelace');
    expect(draft.title, 'A letter');
    expect(draft.content, 'Dear Ada,');
    expect(draft.themeId, 'vintage');
    await cubit.close();
  });

  test('unknown themes fall back to classic', () async {
    final cubit = ComposeLetterCubit()..setTheme('neon');

    expect(cubit.state.themeId, LetterThemes.classic.id);
    await cubit.close();
  });

  test('clearRecipient resets the recipient', () async {
    final cubit = ComposeLetterCubit()
      ..setRecipient(recipient)
      ..clearRecipient();

    expect(cubit.state.recipient, isNull);
    await cubit.close();
  });
}
