import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';

import '../../../../test_factory.dart';

SharedContact _contact({
  String? givenName,
  String? familyName,
  String? companyName,
}) => SharedContact(
  id: '1',
  givenName: givenName,
  familyName: familyName,
  companyName: companyName,
);

void main() {
  group('displayName', () {
    test('is the full name with the company in brackets', () {
      final contact = _contact(
        givenName: 'Jan',
        familyName: 'Jansen',
        companyName: 'Voys',
      );

      expect(contact.displayName, 'Jan Jansen (Voys)');
    });

    test('is the full name without a company', () {
      expect(
        _contact(givenName: 'Jan', familyName: 'Jansen').displayName,
        'Jan Jansen',
      );
      expect(
        _contact(givenName: 'Jan', companyName: ' ').displayName,
        'Jan',
      );
    });

    test('is a single name when only one is set', () {
      expect(_contact(familyName: 'Jansen').displayName, 'Jansen');
      expect(_contact(givenName: 'Jan', familyName: '').displayName, 'Jan');
    });

    test('is the company without a personal name', () {
      expect(_contact(companyName: 'Voys').displayName, 'Voys');
      expect(
        _contact(
          givenName: ' ',
          familyName: '',
          companyName: 'Voys',
        ).displayName,
        'Voys',
      );
    });

    test('is empty without any name', () {
      expect(_contact().displayName, isEmpty);
    });
  });

  group('simpleDisplayName', () {
    test('leaves out the company when there is a personal name', () {
      final contact = _contact(
        givenName: 'Jan',
        familyName: 'Jansen',
        companyName: 'Voys',
      );

      expect(contact.simpleDisplayName, 'Jan Jansen');
    });

    test('is the company without a personal name', () {
      expect(_contact(companyName: 'Voys').simpleDisplayName, 'Voys');
    });

    test('is empty without any name', () {
      expect(_contact().simpleDisplayName, isEmpty);
    });
  });

  group('withoutCallingCode', () {
    test('replaces the calling code with a 0', () {
      final number = TestFactory.sharedContactPhoneNumber(
        phoneNumberFlat: TestFactory.mobileNumber,
      );

      expect(number.withoutCallingCode, '0612345678');
    });

    test('keeps a number that does not contain the calling code', () {
      final number = TestFactory.sharedContactPhoneNumber(
        phoneNumberFlat: '0612345678',
      );

      expect(number.withoutCallingCode, '0612345678');
    });

    test('keeps the number without a calling code', () {
      final number = TestFactory.sharedContactPhoneNumber(
        phoneNumberFlat: TestFactory.mobileNumber,
        callingCode: null,
      );

      expect(number.withoutCallingCode, TestFactory.mobileNumber);
    });
  });

  test('reads snake case JSON', () {
    final contact = SharedContact.fromJson({
      'id': '1',
      'given_name': 'Jan',
      'family_name': 'Jansen',
      'company_name': 'Voys',
      'phone_numbers': [
        {
          'phone_number_flat': TestFactory.mobileNumber,
          'phone_number_pretty': '06 12345678',
          'calling_code': '31',
        },
      ],
    });

    expect(
      contact,
      _contact(
        givenName: 'Jan',
        familyName: 'Jansen',
        companyName: 'Voys',
      ).copyWith(
        phoneNumbers: [
          TestFactory.sharedContactPhoneNumber(
            phoneNumberFlat: TestFactory.mobileNumber,
            phoneNumberPretty: '06 12345678',
          ),
        ],
      ),
    );
  });

  test('defaults to no phone numbers', () {
    expect(SharedContact.fromJson({'id': null}).phoneNumbers, isEmpty);
  });
}
