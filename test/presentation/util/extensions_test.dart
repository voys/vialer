import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/presentation/util/extensions.dart';

import '../../test_factory.dart';

void main() {
  group('removePrefixFromLonger', () {
    test('removes the prefix from a longer string', () {
      expect('0123'.removePrefixFromLonger('0'), '123');
    });

    test('keeps a string that is only the prefix', () {
      expect('0'.removePrefixFromLonger('0'), '0');
    });

    test('keeps a string shorter than the prefix', () {
      expect('0'.removePrefixFromLonger('00'), '0');
    });

    test('keeps a string that does not start with the prefix', () {
      expect('123'.removePrefixFromLonger('0'), '123');
    });

    test('only removes the prefix once', () {
      expect('00123'.removePrefixFromLonger('0'), '0123');
    });
  });

  group('formatForPhoneNumberQuery', () {
    test('removes a leading 00 international prefix', () {
      expect('0031612345678'.formatForPhoneNumberQuery(), '31612345678');
    });

    test('removes a leading 0 trunk prefix', () {
      expect('0612345678'.formatForPhoneNumberQuery(), '612345678');
    });

    test('keeps a number with a + prefix', () {
      expect(
        TestFactory.mobileNumber.formatForPhoneNumberQuery(),
        TestFactory.mobileNumber,
      );
    });

    test('keeps a number without a prefix', () {
      expect('241'.formatForPhoneNumberQuery(), '241');
    });

    test('removes at most three leading zeros', () {
      expect('0001'.formatForPhoneNumberQuery(), '1');
      expect('00001'.formatForPhoneNumberQuery(), '01');
    });

    test('turns a lone 0 into an empty query', () {
      expect('0'.formatForPhoneNumberQuery(), '');
    });
  });
}
