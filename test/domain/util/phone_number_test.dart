import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/util/phone_number.dart';

void main() {
  test('it can properly determine if a number is internal or not', () {
    expect('456'.isInternalNumber, isTrue);
    expect('4445'.isInternalNumber, isTrue);
    expect('123'.isInternalNumber, isTrue);
    expect('982'.isInternalNumber, isTrue);
    expect('0611112222'.isInternalNumber, isFalse);
    expect('00611112222'.isInternalNumber, isFalse);
    expect('+31611112222'.isInternalNumber, isFalse);
    // Luxembourg number
    expect('+351112222'.isInternalNumber, isFalse);
  });

  group('isInternalNumber', () {
    test('is true up to and including 10 characters', () {
      expect('1234567890'.isInternalNumber, isTrue);
    });

    test('is false from 11 characters onwards', () {
      expect('12345678901'.isInternalNumber, isFalse);
    });

    test('is false for a short number starting with 0', () {
      expect('0800'.isInternalNumber, isFalse);
    });

    test('is false for a short number starting with +', () {
      expect('+112'.isInternalNumber, isFalse);
    });
  });

  group('looksLikePhoneNumber', () {
    test('is true for digits only', () {
      expect('0612345678'.looksLikePhoneNumber, isTrue);
    });

    test('is true for an international number', () {
      expect('+31612345678'.looksLikePhoneNumber, isTrue);
    });

    test('is true for a formatted number with brackets and spaces', () {
      expect('(+31) 6 1234 5678'.looksLikePhoneNumber, isTrue);
    });

    test('is false for an empty string', () {
      expect(''.looksLikePhoneNumber, isFalse);
    });

    test('is false when it contains letters', () {
      expect('call 0612345678'.looksLikePhoneNumber, isFalse);
    });

    test('is false when it contains dashes', () {
      expect('06-12345678'.looksLikePhoneNumber, isFalse);
    });

    test('is false for a DTMF-like string with * or #', () {
      expect('*31#'.looksLikePhoneNumber, isFalse);
    });
  });
}
