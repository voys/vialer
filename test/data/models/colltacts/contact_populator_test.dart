import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:test/test.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/call_records/item.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/colltacts/contact_populator.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';

import '../../../test_factory.dart';
@GenerateNiceMocks([MockSpec<ContactRepository>()])
@GenerateNiceMocks([MockSpec<StorageRepository>()])
import 'contact_populator_test.mocks.dart';

void main() {
  /// These are the two types of numbers we need to worry about as the API
  /// should always return them formatted in these two ways.
  const externalNumber = '+31612345678';
  const internalNumber = '241';

  test('External number matches contact number exactly', () async {
    await _expectsToMatchContact(
      numberInCallRecord: externalNumber,
      numbersInContacts: [externalNumber],
    );
  });

  test('External number matches shared contact number exactly', () async {
    await _expectsToMatchContact(
      numberInCallRecord: externalNumber,
      numbersInContacts: [],
      numbersInSharedContacts: [externalNumber],
    );
  });

  test('Internal number matches contact number exactly', () async {
    await _expectsToMatchContact(
      numberInCallRecord: internalNumber,
      numbersInContacts: [internalNumber],
    );
  });

  test('Internal number matches shared contact number exactly', () async {
    await _expectsToMatchContact(
      numberInCallRecord: internalNumber,
      numbersInContacts: [],
      numbersInSharedContacts: [internalNumber],
    );
  });

  test('External number matches contact without country code', () async {
    await _expectsToMatchContact(
      numberInCallRecord: externalNumber,
      numbersInContacts: ['0612345678'],
    );
  });

  test('External number matches shared contact without country code', () async {
    await _expectsToMatchContact(
      numberInCallRecord: externalNumber,
      numbersInContacts: [],
      numbersInSharedContacts: ['0612345678'],
    );
  });

  test('Internal number does not match with country code', () async {
    await _expectsNotToMatchContact(
      numberInCallRecord: internalNumber,
      numbersInContacts: ['+31241'],
    );
  });

  test(
    'Internal number does not match with shared contact country code',
    () async {
      await _expectsNotToMatchContact(
        numberInCallRecord: internalNumber,
        numbersInContacts: [],
        numbersInSharedContacts: ['+31241'],
      );
    },
  );

  test('External number matches a contact number with spaces', () async {
    await _expectsToMatchContact(
      numberInCallRecord: externalNumber,
      numbersInContacts: ['+31 6 12345678'],
    );
  });

  test('National number matches a contact number with country code', () async {
    await _expectsToMatchContact(
      numberInCallRecord: '0612345678',
      numbersInContacts: ['+31 6 12345678'],
    );
  });

  test(
    'External number matches a national contact number with spaces',
    () async {
      await _expectsToMatchContact(
        numberInCallRecord: externalNumber,
        numbersInContacts: ['06 12345678'],
      );
    },
  );

  test('External number does not match a different number', () async {
    await _expectsNotToMatchContact(
      numberInCallRecord: externalNumber,
      numbersInContacts: ['+31612345679'],
      numbersInSharedContacts: ['+31612345679'],
    );
  });

  group('populate', () {
    test('prefers a phone contact over a shared contact', () async {
      final contact = _generateDummyContact(externalNumber);
      final populator = CallRecordContactPopulator(
        _contactRepository([contact]),
        _storageRepository([_generateDummySharedContact(externalNumber)]),
      );

      final result = await populator.populate(
        _generateDummyCallRecordsForNumber(externalNumber),
      );

      expect(result.single.contact, contact);
    });

    test('looks up the destination of an outbound call', () async {
      final contact = _generateDummyContact(externalNumber);
      final populator = CallRecordContactPopulator(
        _contactRepository([contact]),
        _storageRepository([]),
      );

      final result = await populator.populate([
        _callRecord(
          direction: Direction.outbound,
          caller: internalNumber,
          destination: externalNumber,
        ),
        _callRecord(caller: internalNumber, destination: externalNumber),
      ]);

      expect(result.first.contact, contact);
      expect(result.last.contact, isNull);
    });

    test('converts a shared contact to a contact', () async {
      final populator = CallRecordContactPopulator(
        _contactRepository([]),
        _storageRepository([
          TestFactory.sharedContact(
            id: 'shared',
            givenName: 'Jan',
            familyName: 'Jansen',
            companyName: 'Voys',
            phoneNumbers: [
              TestFactory.sharedContactPhoneNumber(
                phoneNumberFlat: externalNumber,
              ),
            ],
          ),
        ]),
      );

      final result = await populator.populate(
        _generateDummyCallRecordsForNumber('0612345678'),
      );
      final contact = result.single.contact!;

      expect(contact.identifier, 'shared');
      expect(contact.givenName, 'Jan');
      expect(contact.familyName, 'Jansen');
      expect(contact.company, 'Voys');
      expect(contact.chosenName, 'Jan Jansen (Voys)');
      expect(contact.phoneNumbers, [
        const Item(label: '', value: externalNumber),
      ]);
      expect(contact.emails, isEmpty);
    });

    test('keeps every call record in order', () async {
      final populator = CallRecordContactPopulator(
        _contactRepository([]),
        _storageRepository([]),
      );
      final records = [
        _callRecord(caller: '201', destination: '202'),
        _callRecord(caller: '203', destination: '204'),
      ];

      final result = await populator.populate(records);

      expect(result.map((r) => r.id), records.map((r) => r.id));
    });
  });

  group('populateForClientCalls', () {
    test('looks up both the caller and the destination', () async {
      final callerContact = _generateDummyContact(externalNumber);
      final destinationContact = _generateDummyContact('0201234567');
      final populator = CallRecordContactPopulator(
        _contactRepository([callerContact, destinationContact]),
        _storageRepository([]),
      );

      final result = await populator.populateForClientCalls([
        _clientCallRecord(caller: externalNumber, destination: '0201234567'),
      ]);

      expect(result.single.callerContact, callerContact);
      expect(result.single.destinationContact, destinationContact);
    });

    test('falls back to shared contacts', () async {
      final populator = CallRecordContactPopulator(
        _contactRepository([]),
        _storageRepository([_generateDummySharedContact(externalNumber)]),
      );

      final result = await populator.populateForClientCalls([
        _clientCallRecord(caller: '201', destination: externalNumber),
      ]);

      expect(result.single.callerContact, isNull);
      expect(result.single.destinationContact?.identifier, '123');
    });
  });
}

MockContactRepository _contactRepository(List<Contact> contacts) {
  final repository = MockContactRepository();
  when(repository.getContacts()).thenAnswer((_) async => contacts);
  return repository;
}

MockStorageRepository _storageRepository(List<SharedContact> contacts) {
  final repository = MockStorageRepository();
  when(repository.sharedContacts).thenReturn(contacts);
  return repository;
}

CallRecord _callRecord({
  required String caller,
  required String destination,
  Direction direction = Direction.inbound,
}) => TestFactory.callRecord(
  callDirection: direction,
  caller: TestFactory.callParty(number: caller),
  destination: TestFactory.callParty(number: destination),
);

ClientCallRecord _clientCallRecord({
  required String caller,
  required String destination,
}) => TestFactory.clientCallRecord(
  caller: TestFactory.callParty(number: caller),
  destination: TestFactory.callParty(number: destination),
);

Future<void> _expectsToMatchContact({
  required String numberInCallRecord,
  required List<String> numbersInContacts,
  List<String> numbersInSharedContacts = const [],
}) => _expectContactMatching(
  numberInCallRecord,
  numbersInContacts,
  numbersInSharedContacts,
  shouldMatch: true,
);

Future<void> _expectsNotToMatchContact({
  required String numberInCallRecord,
  required List<String> numbersInContacts,
  List<String> numbersInSharedContacts = const [],
}) => _expectContactMatching(
  numberInCallRecord,
  numbersInContacts,
  numbersInSharedContacts,
  shouldMatch: false,
);

Future<void> _expectContactMatching(
  String numberInCallRecord,
  List<String> numbersInContacts,
  List<String> numbersInSharedContacts, {
  required bool shouldMatch,
}) async {
  final records = _generateDummyCallRecordsForNumber(numberInCallRecord);
  final result = await CallRecordContactPopulator(
    await _createMockWithStoredNumbers(numbersInContacts),
    await _createMockWithStorageRepository(numbersInSharedContacts),
  ).populate(records);
  expect(
    result.first.contact,
    shouldMatch ? isNotNull : isNull,
    reason: shouldMatch
        ? 'Unable to find match for '
              '"$numberInCallRecord" in $numbersInContacts'
        : 'Match found for "$numberInCallRecord" '
              'in $numbersInContacts when one was not expected.',
  );
}

List<CallRecord> _generateDummyCallRecordsForNumber(String number) => [
  CallRecordWithoutContact(
    id: 'dummyId',
    callType: CallType.colleague,
    callDirection: Direction.inbound,
    answered: true,
    answeredElsewhere: false,
    duration: const Duration(seconds: 5),
    date: DateTime.now(),
    caller: CallParty(
      name: 'CallerName',
      number: number,
      type: CallerType.app,
    ),
    destination: CallParty(
      name: 'CallerName',
      number: number,
      type: CallerType.app,
    ),
  ),
];

Future<MockContactRepository> _createMockWithStoredNumbers(
  List<String> numbers,
) async {
  final contactRepositoryMock = MockContactRepository();

  when(contactRepositoryMock.getContacts()).thenAnswer(
    (_) async => numbers.map(_generateDummyContact).toList(),
  );

  return contactRepositoryMock;
}

Future<MockStorageRepository> _createMockWithStorageRepository(
  List<String> numbers,
) async {
  final contactRepositoryMock = MockStorageRepository();

  when(contactRepositoryMock.sharedContacts).thenAnswer(
    (_) => numbers.map(_generateDummySharedContact).toList(),
  );

  return contactRepositoryMock;
}

Contact _generateDummyContact(String number) => Contact(
  givenName: 'Foo',
  middleName: 'Bar',
  familyName: 'Baz',
  chosenName: 'Fred',
  phoneNumbers: [
    Item(label: 'Mobile', value: number),
  ],
  emails: [
    const Item(label: 'Main', value: 'foo@acme.com'),
  ],
  identifier: '123',
  company: 'acme',
  avatarPath: null,
);

SharedContact _generateDummySharedContact(String number) => SharedContact(
  givenName: 'Foo',
  familyName: 'Baz',
  companyName: 'acme',
  phoneNumbers: [SharedContactPhoneNumber(phoneNumberFlat: number)],
  id: '123',
);
