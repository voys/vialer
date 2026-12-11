import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/voipgrid/voipgrid_api_resource_collector.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../chopper_responses.dart';

void main() {
  late MockSharedContactsService service;
  late SharedContactsRepository repository;

  setUp(() {
    provideDummyResponses();
    service = MockSharedContactsService();
    repository = SharedContactsRepository(
      service,
      VoipgridApiResourceCollector(),
    );
  });

  group('getSharedContacts', () {
    test('maps the contacts from every page', () async {
      when(service.getSharedContacts()).thenAnswer(
        (_) async => successResponse({
          'next': 'page-2',
          'items': [
            {
              'id': 'contact-1',
              'given_name': 'Jane',
              'family_name': 'Dijk',
              'company_name': 'Voys',
              'phone_numbers': [
                {
                  'phone_number_flat': '+31201234567',
                  'phone_number_pretty': '+31 20 123 4567',
                  'calling_code': '31',
                },
              ],
            },
          ],
        }),
      );
      when(service.getSharedContacts(page: 2)).thenAnswer(
        (_) async => successResponse({
          'next': null,
          'items': [
            {'id': 'contact-2', 'company_name': 'Acme'},
          ],
        }),
      );

      final contacts = await repository.getSharedContacts(TestFactory.user());

      expect(contacts, const [
        SharedContact(
          id: 'contact-1',
          givenName: 'Jane',
          familyName: 'Dijk',
          companyName: 'Voys',
          phoneNumbers: [
            SharedContactPhoneNumber(
              phoneNumberFlat: '+31201234567',
              phoneNumberPretty: '+31 20 123 4567',
              callingCode: '31',
            ),
          ],
        ),
        SharedContact(id: 'contact-2', companyName: 'Acme'),
      ]);
    });

    test('leaves out the placeholder for unlinked voip accounts', () async {
      when(service.getSharedContacts()).thenAnswer(
        (_) async => successResponse({
          'next': null,
          'items': [
            {'id': 'fake', 'given_name': '__UNLINKED_VOIP_ACCOUNTS__'},
            {'id': 'real', 'given_name': 'Jane'},
          ],
        }),
      );

      final contacts = await repository.getSharedContacts(TestFactory.user());

      expect(contacts.map((c) => c.id), ['real']);
    });

    test('is empty when the request fails', () async {
      when(
        service.getSharedContacts(page: anyNamed('page')),
      ).thenAnswer((_) async => errorResponse(500));

      expect(await repository.getSharedContacts(TestFactory.user()), isEmpty);
    });
  });

  group('createSharedContact', () {
    test('sends the contact with flat phone numbers', () async {
      when(
        service.createSharedContact(any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.createSharedContact('Jane', 'Dijk', 'Voys', [
        TestFactory.mobileNumber,
        '+31201234567',
      ]);

      verify(
        service.createSharedContact({
          'given_name': 'Jane',
          'family_name': 'Dijk',
          'company_name': 'Voys',
          'phone_numbers': [
            {'phone_number_flat': TestFactory.mobileNumber},
            {'phone_number_flat': '+31201234567'},
          ],
        }),
      );
    });

    test('sends empty strings for missing names', () async {
      when(
        service.createSharedContact(any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.createSharedContact(null, null, null);

      verify(
        service.createSharedContact({
          'given_name': '',
          'family_name': '',
          'company_name': '',
          'phone_numbers': <Map<String, String>>[],
        }),
      );
    });

    test('throws when the request fails', () async {
      when(
        service.createSharedContact(any),
      ).thenAnswer((_) async => errorResponse(400));

      expect(
        repository.createSharedContact('Jane', null, null),
        throwsException,
      );
    });
  });

  group('updateSharedContact', () {
    test('sends the contact for the given id', () async {
      when(
        service.updateSharedContact(any, any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.updateSharedContact('contact-1', 'Jane', null, 'Voys', [
        TestFactory.mobileNumber,
      ]);

      verify(
        service.updateSharedContact('contact-1', {
          'given_name': 'Jane',
          'family_name': '',
          'company_name': 'Voys',
          'phone_numbers': [
            {'phone_number_flat': TestFactory.mobileNumber},
          ],
        }),
      );
    });

    test('throws when the request fails', () async {
      when(
        service.updateSharedContact(any, any),
      ).thenAnswer((_) async => errorResponse(404));

      expect(
        repository.updateSharedContact('contact-1', 'Jane', null, null),
        throwsException,
      );
    });
  });

  group('deleteSharedContact', () {
    test('deletes the contact with the given id', () async {
      when(
        service.deleteSharedContact(any),
      ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

      await repository.deleteSharedContact('contact-1');

      verify(service.deleteSharedContact('contact-1'));
    });

    test('throws when the request fails', () async {
      when(
        service.deleteSharedContact(any),
      ).thenAnswer((_) async => errorResponse(404));

      expect(repository.deleteSharedContact('contact-1'), throwsException);
    });
  });
}
