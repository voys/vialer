import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/util/search.dart';

import '../../../../../../test_factory.dart';

void main() {
  group('contact', () {
    final contact = Colltact.contact(
      TestFactory.contact(
        givenName: 'Jan',
        familyName: 'de Vries',
        company: 'Voys',
        emails: [TestFactory.item(label: 'work', value: 'Jan@Example.com')],
        phoneNumbers: [TestFactory.item(value: '+31 6 12345678')],
      ),
    );

    test('matches part of the name', () {
      expect(contact.matchesSearchTerm('de vr'), isTrue);
    });

    test('matches the company', () {
      expect(contact.matchesSearchTerm('voy'), isTrue);
    });

    test('matches the email address regardless of case', () {
      expect(contact.matchesSearchTerm('jan@example'), isTrue);
    });

    test('matches the phone number ignoring its spaces', () {
      expect(contact.matchesSearchTerm('+31612345678'), isTrue);
    });

    test('matches a national number by dropping the leading zero', () {
      expect(contact.matchesSearchTerm('0612345678'), isTrue);
    });

    test('matches an international number written with 00', () {
      expect(contact.matchesSearchTerm('0031612345678'), isTrue);
    });

    test('matches everything for an empty term', () {
      expect(contact.matchesSearchTerm(''), isTrue);
    });

    test('does not match an unrelated term', () {
      expect(contact.matchesSearchTerm('piet'), isFalse);
      expect(contact.matchesSearchTerm('0207654321'), isFalse);
    });

    test('does not match a contact without a company on company', () {
      final colltact = Colltact.contact(
        TestFactory.contact(givenName: 'Jan', familyName: 'Smit'),
      );

      expect(colltact.matchesSearchTerm('voys'), isFalse);
    });
  });

  group('shared contact', () {
    final sharedContact = Colltact.sharedContact(
      TestFactory.sharedContact(
        givenName: 'Piet',
        familyName: 'Jansen',
        companyName: 'Bakkerij',
        phoneNumbers: [
          TestFactory.sharedContactPhoneNumber(
            phoneNumberFlat: TestFactory.mobileNumber,
          ),
        ],
      ),
    );

    test('matches the name', () {
      expect(sharedContact.matchesSearchTerm('piet j'), isTrue);
    });

    test('matches the company', () {
      expect(sharedContact.matchesSearchTerm('bakker'), isTrue);
    });

    test('matches a national number by dropping the leading zero', () {
      expect(sharedContact.matchesSearchTerm('0612345678'), isTrue);
    });

    test('matches the second phone number', () {
      final colltact = Colltact.sharedContact(
        TestFactory.sharedContact(
          phoneNumbers: [
            TestFactory.sharedContactPhoneNumber(phoneNumberFlat: '+3120'),
            TestFactory.sharedContactPhoneNumber(
              phoneNumberFlat: TestFactory.mobileNumber,
            ),
          ],
        ),
      );

      expect(colltact.matchesSearchTerm('612345'), isTrue);
    });

    test('does not match an unrelated term', () {
      expect(sharedContact.matchesSearchTerm('klaas'), isFalse);
    });
  });

  group('colleague', () {
    final colleague = Colltact.colleague(
      TestFactory.colleague(
        name: 'Klaas Bakker',
        destination: const ColleagueDestination(
          number: '201',
          type: ColleagueDestinationType.app,
        ),
      ),
    );

    test('matches the name', () {
      expect(colleague.matchesSearchTerm('klaas'), isTrue);
    });

    test('matches the number', () {
      expect(colleague.matchesSearchTerm('20'), isTrue);
    });

    test('does not match an unrelated term', () {
      expect(colleague.matchesSearchTerm('piet'), isFalse);
      expect(colleague.matchesSearchTerm('301'), isFalse);
    });

    test('matches a colleague without a number on name only', () {
      final colltact = Colltact.colleague(
        TestFactory.colleague(name: 'Klaas').copyWith(destination: null),
      );

      expect(colltact.matchesSearchTerm('klaas'), isTrue);
      expect(colltact.matchesSearchTerm('201'), isFalse);
    });

    test('matches the number of an unconnected voip account', () {
      final colltact = Colltact.colleague(
        TestFactory.unconnectedVoipAccount(number: '305'),
      );

      expect(colltact.matchesSearchTerm('305'), isTrue);
    });
  });
}
