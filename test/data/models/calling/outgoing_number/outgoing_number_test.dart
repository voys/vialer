import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';

import '../../../../test_factory.dart';

OutgoingNumber _roundTrip(OutgoingNumber number) => OutgoingNumber.fromJson(
  jsonDecode(jsonEncode(OutgoingNumber.serializeToJson(number))),
);

void main() {
  group('fromNumber', () {
    test('creates a suppressed number from "suppressed"', () {
      expect(
        OutgoingNumber.fromNumber('suppressed'),
        isA<SuppressedOutgoingNumber>(),
      );
    });

    test('creates an unsuppressed number from anything else', () {
      final number = OutgoingNumber.fromNumber(TestFactory.mobileNumber);

      expect(number, isA<UnsuppressedOutgoingNumber>());
      expect(number.valueOrEmpty, TestFactory.mobileNumber);
    });

    test('treats an empty string as an unsuppressed number', () {
      expect(OutgoingNumber.fromNumber(''), isA<UnsuppressedOutgoingNumber>());
    });
  });

  group('fromJson', () {
    test('reads a legacy plain string', () {
      expect(
        OutgoingNumber.fromJson(TestFactory.mobileNumber),
        const OutgoingNumber.unsuppressed(TestFactory.mobileNumber),
      );
      expect(
        OutgoingNumber.fromJson('suppressed'),
        isA<SuppressedOutgoingNumber>(),
      );
    });

    test('round trips every kind of number', () {
      final unsuppressed = TestFactory.outgoingNumber(description: 'Sales');

      final roundTripped = _roundTrip(unsuppressed);
      expect(roundTripped, unsuppressed);
      expect(roundTripped.descriptionOrEmpty, 'Sales');

      expect(
        _roundTrip(const OutgoingNumber.suppressed()),
        isA<SuppressedOutgoingNumber>(),
      );
      expect(
        _roundTrip(const OutgoingNumber.empty()),
        isA<EmptyOutgoingNumber>(),
      );
      expect(
        _roundTrip(const OutgoingNumber.section()),
        isA<OutgoingNumberSection>(),
      );
    });

    test('round trips through the outgoing number setting converter', () {
      final number = TestFactory.outgoingNumber();

      final json = CallSetting.outgoingNumber.valueToJson(number);

      expect(CallSetting.outgoingNumber.valueFromJson(json), number);
    });
  });

  group('equality', () {
    test('unsuppressed numbers are equal by number only', () {
      expect(
        const OutgoingNumber.unsuppressed('+3120', description: 'a'),
        const OutgoingNumber.unsuppressed('+3120', description: 'b'),
      );
    });

    test('unsuppressed numbers with different numbers are not equal', () {
      expect(
        const OutgoingNumber.unsuppressed('+3120'),
        isNot(const OutgoingNumber.unsuppressed('+3121')),
      );
    });

    test('suppressed numbers are equal', () {
      expect(
        const OutgoingNumber.suppressed(),
        const OutgoingNumber.suppressed(),
      );
    });

    test('suppressed and unsuppressed numbers are not equal', () {
      expect(
        const OutgoingNumber.suppressed(),
        isNot(const OutgoingNumber.unsuppressed('suppressed')),
      );
    });

    test('is not equal to something that is not an outgoing number', () {
      // ignore: unrelated_type_equality_checks
      expect(const OutgoingNumber.unsuppressed('+3120') == '+3120', isFalse);
    });

    test('equal numbers have equal hash codes', () {
      expect(
        const OutgoingNumber.unsuppressed('+3120', description: 'a').hashCode,
        const OutgoingNumber.unsuppressed('+3120').hashCode,
      );
    });

    test('works for lookups in sets', () {
      const all = [
        OutgoingNumber.unsuppressed('+3120', description: 'a'),
        OutgoingNumber.unsuppressed('+3120', description: 'b'),
        OutgoingNumber.suppressed(),
        OutgoingNumber.suppressed(),
      ];

      final numbers = {...all};

      expect(numbers, hasLength(2));
    });
  });

  group('getters', () {
    test('isSuppressed is only true for a suppressed number', () {
      expect(const OutgoingNumber.suppressed().isSuppressed, isTrue);
      expect(TestFactory.outgoingNumber().isSuppressed, isFalse);
      expect(const OutgoingNumber.empty().isSuppressed, isFalse);
    });

    test('hasDescription requires a non blank description', () {
      expect(
        TestFactory.outgoingNumber(description: 'Sales').hasDescription,
        isTrue,
      );
      expect(
        TestFactory.outgoingNumber(description: ' ').hasDescription,
        isFalse,
      );
      expect(TestFactory.outgoingNumber().hasDescription, isFalse);
      expect(const OutgoingNumber.suppressed().hasDescription, isFalse);
    });

    test('descriptionOrEmpty is empty without a description', () {
      expect(
        TestFactory.outgoingNumber(description: 'Sales').descriptionOrEmpty,
        'Sales',
      );
      expect(TestFactory.outgoingNumber().descriptionOrEmpty, isEmpty);
      expect(const OutgoingNumber.suppressed().descriptionOrEmpty, isEmpty);
    });

    test('valueOrEmpty is only the number for an unsuppressed number', () {
      expect(
        TestFactory.outgoingNumber(
          number: TestFactory.mobileNumber,
        ).valueOrEmpty,
        TestFactory.mobileNumber,
      );
      expect(const OutgoingNumber.suppressed().valueOrEmpty, isEmpty);
      expect(const OutgoingNumber.empty().valueOrEmpty, isEmpty);
    });
  });
}
