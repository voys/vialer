import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/authentication/validate_password.dart';

void main() {
  final validatePassword = ValidatePassword();

  group('hasValidPasswordFormat', () {
    test('returns true for valid password format', () async {
      const password = 'Abc123!';
      final result = await validatePassword(password);
      expect(result, true);
    });

    test('returns false for password with less than 6 characters', () async {
      const password = 'Abc12';
      final result = await validatePassword(password);
      expect(result, false);
    });

    test(
      'returns false for password without non-alphabetical character',
      () async {
        const password = 'Abcdefg';
        final result = await validatePassword(password);
        expect(result, false);
      },
    );

    test('accepts exactly 6 characters', () async {
      expect(await validatePassword('abcde1'), isTrue);
    });

    test('accepts a space as the non-alphabetical character', () async {
      expect(await validatePassword('abc def'), isTrue);
    });

    test('rejects an empty password', () async {
      expect(await validatePassword(''), isFalse);
    });

    test('rejects a password of only 5 digits', () async {
      expect(await validatePassword('12345'), isFalse);
    });
  });
}
