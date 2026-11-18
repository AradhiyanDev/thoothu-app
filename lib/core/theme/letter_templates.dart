import 'package:equatable/equatable.dart';

/// Optional writing prompt a person can start from. The prompt only fills an
/// empty letter; anything already written is never overwritten automatically.
class LetterTemplate extends Equatable {
  const LetterTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.body,
  });

  final String id;
  final String name;
  final String description;
  final String body;

  @override
  List<Object?> get props => [id, name, body];
}

abstract final class LetterTemplates {
  static const justBecause = LetterTemplate(
    id: 'just_because',
    name: 'Just because',
    description: 'A small note with no reason needed',
    body:
        'My dearest,\n\n'
        'I was thinking about you today and wanted you to know it. '
        'Nothing big happened — I simply smiled when you crossed my mind.\n\n'
        'I hope your day is gentle. I hope you feel loved.\n\n'
        'Always yours',
  );

  static const goodMorning = LetterTemplate(
    id: 'good_morning',
    name: 'Good morning',
    description: 'A soft start to their day',
    body:
        'Good morning, my love,\n\n'
        'Before the day gets loud, I wanted to be the first to tell you: '
        'you are loved, you are thought of, and you make ordinary mornings '
        'feel like something worth waking up for.\n\n'
        'Have a beautiful day.\n\n'
        'With all my heart',
  );

  static const missingYou = LetterTemplate(
    id: 'missing_you',
    name: 'Missing you',
    description: 'For the distance that feels too long',
    body:
        'My love,\n\n'
        'I miss you in the quiet places — the empty chair, the song we like, '
        'the pause before I remember you are not beside me right now.\n\n'
        'Distance is only geography. You are still the first person I want '
        'to tell everything to.\n\n'
        'Come home to me soon.',
  );

  static const anniversary = LetterTemplate(
    id: 'anniversary',
    name: 'Anniversary',
    description: 'A little vow, written again',
    body:
        'My dearest,\n\n'
        'Another year, another hundred small moments I would choose again. '
        'Thank you for the laughter, the patience, and the life we keep '
        'building together.\n\n'
        'I would still pick you. I will always pick you.\n\n'
        'Forever yours',
  );

  static const apology = LetterTemplate(
    id: 'apology',
    name: 'A gentle apology',
    description: 'Words for when sorry needs to be said well',
    body:
        'My love,\n\n'
        'I have been sitting with the way things went, and I want to say this '
        'properly: I am sorry. Not just for the moment, but for the hurt it '
        'caused you.\n\n'
        'You matter more to me than being right. I am listening, and I want '
        'to do better.\n\n'
        'With love and a humble heart',
  );

  static const all = [
    justBecause,
    goodMorning,
    missingYou,
    anniversary,
    apology,
  ];

  static LetterTemplate? byId(String? id) {
    if (id == null) return null;
    for (final template in all) {
      if (template.id == id) return template;
    }
    return null;
  }
}
