import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/presentation/util/pigeon.dart';

import '../../../test_factory.dart';

final _byGivenName = ContactSort(orderBy: OrderBy.givenName);
final _byFamilyName = ContactSort(orderBy: OrderBy.familyName);

void main() {
  group('name', () {
    test('is the colleague name', () {
      final colleague = TestFactory.colleague(name: 'Jan');

      expect(Colltact.colleague(colleague).name, 'Jan');
    });

    test('is the contact display name', () {
      final contact = TestFactory.contact(
        givenName: 'Jan',
        familyName: 'Jansen',
      );

      expect(Colltact.contact(contact).name, 'Jan Jansen');
    });

    test('is the shared contact display name', () {
      final contact = TestFactory.sharedContact(
        givenName: 'Jan',
        familyName: 'Jansen',
        companyName: 'Voys',
      );

      expect(Colltact.sharedContact(contact).name, 'Jan Jansen (Voys)');
    });
  });

  group('getSortKey', () {
    test('is the lower case colleague name for any sort order', () {
      final colltact = Colltact.colleague(TestFactory.colleague(name: 'Jan'));

      expect(colltact.getSortKey(_byGivenName), 'jan');
      expect(colltact.getSortKey(_byFamilyName), 'jan');
    });

    test('is the lower case shared contact display name', () {
      final colltact = Colltact.sharedContact(
        TestFactory.sharedContact(givenName: 'Jan', familyName: 'Jansen'),
      );

      expect(colltact.getSortKey(_byFamilyName), 'jan jansen');
    });

    test('is the given or family name of a contact', () {
      final colltact = Colltact.contact(
        TestFactory.contact(givenName: 'Jan', familyName: 'Jansen'),
      );

      expect(colltact.getSortKey(_byGivenName), 'jan');
      expect(colltact.getSortKey(_byFamilyName), 'jansen');
    });

    test('sorts by given name when no order is set', () {
      final colltact = Colltact.contact(
        TestFactory.contact(givenName: 'Jan', familyName: 'Jansen'),
      );

      expect(colltact.getSortKey(ContactSort()), 'jan');
    });

    test('falls back to the display name without a given name', () {
      final colltact = Colltact.contact(
        TestFactory.contact(company: 'Voys').copyWith(
          givenName: null,
          familyName: null,
        ),
      );

      expect(colltact.getSortKey(_byGivenName), 'voys');
    });
  });
}
