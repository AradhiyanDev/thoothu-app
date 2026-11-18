import 'package:flutter_test/flutter_test.dart';
import 'package:thoothu/core/utils/validators.dart';

void main() {
  group('email', () {
    test('accepts a normal address', () {
      expect(Validators.email('ada@example.com'), isNull);
    });

    test('trims surrounding whitespace', () {
      expect(Validators.email('  ada@example.com  '), isNull);
    });

    test('requires a value', () {
      expect(Validators.email(''), 'Please enter your email.');
      expect(Validators.email(null), 'Please enter your email.');
    });

    test('rejects malformed addresses', () {
      expect(Validators.email('ada'), isNotNull);
      expect(Validators.email('ada@'), isNotNull);
      expect(Validators.email('@example.com'), isNotNull);
      expect(Validators.email('ada@example'), isNotNull);
    });
  });

  group('password', () {
    test('requires eight characters', () {
      expect(Validators.password('short'), 'Password must be at least 8 characters.');
      expect(Validators.password('long-enough'), isNull);
    });

    test('requires a value', () {
      expect(Validators.password(null), 'Please enter your password.');
    });

    test('confirmation must match', () {
      expect(Validators.confirmPassword('one', 'one'), isNull);
      expect(Validators.confirmPassword('two', 'one'), 'Passwords do not match.');
      expect(Validators.confirmPassword('', 'one'), 'Please confirm your password.');
    });
  });

  group('username', () {
    test('accepts lowercase letters, digits and underscores', () {
      expect(Validators.username('ada_2026'), isNull);
    });

    test('normalises case before validating', () {
      expect(Validators.username('Ada'), isNull);
    });

    test('rejects short, long and badly shaped names', () {
      expect(Validators.username('ab'), isNotNull);
      expect(Validators.username('a' * 21), isNotNull);
      expect(Validators.username('1ada'), isNotNull);
      expect(Validators.username('ada lovelace'), isNotNull);
      expect(Validators.username('ada-lovelace'), isNotNull);
    });
  });

  group('profile and letter fields', () {
    test('full name has sensible limits', () {
      expect(Validators.fullName('A'), isNotNull);
      expect(Validators.fullName('Ada Lovelace'), isNull);
      expect(Validators.fullName('a' * 61), isNotNull);
    });

    test('letter title and body are bounded', () {
      expect(Validators.letterTitle(' '), 'Give your letter a title.');
      expect(Validators.letterTitle('To my love'), isNull);
      expect(Validators.letterTitle('a' * 101), isNotNull);

      expect(Validators.letterContent(''), 'Your letter is still empty.');
      expect(Validators.letterContent('Dear love,'), isNull);
      expect(Validators.letterContent('a' * 10001), isNotNull);
    });

    test('required uses the supplied message', () {
      expect(
        Validators.required(' ', message: 'Choose someone.'),
        'Choose someone.',
      );
      expect(Validators.required('Ada'), isNull);
    });
  });
}
