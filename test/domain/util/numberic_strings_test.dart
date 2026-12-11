import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/util/numberic_strings.dart';

void main() {
  group('isNumeric', () {
    test('is true for digits', () {
      expect('0612345678'.isNumeric(), isTrue);
    });

    test('is true for a number with a leading 00 international prefix', () {
      expect('0031612345678'.isNumeric(), isTrue);
    });

    test('is true for a decimal number', () {
      expect('1.5'.isNumeric(), isTrue);
    });

    test('is false for an empty string', () {
      expect(''.isNumeric(), isFalse);
    });

    test('is false for letters', () {
      expect('abc'.isNumeric(), isFalse);
    });

    test('is false for digits mixed with letters', () {
      expect('06abc'.isNumeric(), isFalse);
    });
  });
}
