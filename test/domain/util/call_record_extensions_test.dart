import 'package:test/test.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/call_records/item.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/domain/util/call_record_extensions.dart';

import '../../test_factory.dart';
import '../../utils/dependency_locator.dart';

void main() {
  group('hasThirdPartyNumber', () {
    test('is true for a call with an outside number', () {
      expect(_callRecord().hasThirdPartyNumber, isTrue);
    });

    test('is true for a call with a colleague', () {
      expect(
        _callRecord(callType: CallType.colleague).hasThirdPartyNumber,
        isTrue,
      );
    });

    test('is false when the number is blank', () {
      expect(_callRecord(callerNumber: '').hasThirdPartyNumber, isFalse);
    });
  });

  group('isAnonymous', () {
    test('is true when the third party number is anonymous', () {
      expect(_callRecord(callerNumber: 'anonymous').isAnonymous, isTrue);
    });

    test('ignores case and surrounding whitespace', () {
      expect(_callRecord(callerNumber: ' Anonymous ').isAnonymous, isTrue);
    });

    test('is false for a regular number', () {
      expect(_callRecord().isAnonymous, isFalse);
    });

    test('looks at the destination for an outbound call', () {
      final callRecord = TestFactory.callRecord(
        callDirection: Direction.outbound,
        caller: TestFactory.callParty(number: 'anonymous'),
      );

      expect(callRecord.isAnonymous, isFalse);
    });
  });

  group('AI summary', () {
    Future<void> storeUserWithModules(List<Module> modules) =>
        registerInMemoryStorage(
          user: TestFactory.user(
            client: TestFactory.client(enabledModules: modules),
          ),
        );

    test('shows the summary when the client has the module', () async {
      await storeUserWithModules([Module.summarizeCallTranscriptions]);
      final callRecord = TestFactory.callRecord(summary: 'A short call.');

      expect(callRecord.shouldShowAiSummary, isTrue);
      expect(callRecord.shouldShowAiUpsell, isFalse);
    });

    test('shows no summary when the call record has none', () async {
      await storeUserWithModules([Module.summarizeCallTranscriptions]);

      expect(TestFactory.callRecord().shouldShowAiSummary, isFalse);
    });

    test('upsells instead when the client lacks the module', () async {
      await storeUserWithModules([
        Module.callRecording,
        Module.transcribeCallRecordings,
      ]);
      final callRecord = TestFactory.callRecord(summary: 'A short call.');

      expect(callRecord.shouldShowAiSummary, isFalse);
      expect(callRecord.shouldShowAiUpsell, isTrue);
    });

    test('upsells regardless of whether there is a summary', () async {
      await storeUserWithModules([]);

      expect(TestFactory.callRecord().shouldShowAiUpsell, isTrue);
    });
  });

  group('thirdPartyContact', () {
    test('is null for a call record without a contact', () {
      expect(_callRecord().thirdPartyContact, isNull);
    });

    test('is the matched contact for a personal call record', () {
      final contact = _contact();

      expect(_callRecord().withContact(contact).thirdPartyContact, contact);
    });

    test('is the caller contact for an inbound client call', () {
      final contact = _contact();
      final callRecord = _clientCallRecord().withContact(
        callerContact: contact,
      );

      expect(callRecord.thirdPartyContact, contact);
    });

    test('is the destination contact for an outbound client call', () {
      final contact = _contact();
      final callRecord = _clientCallRecord(
        callDirection: Direction.outbound,
      ).withContact(destinationContact: contact);

      expect(callRecord.thirdPartyContact, contact);
    });
  });
}

CallRecord _callRecord({
  CallType callType = CallType.outside,
  String callerNumber = '+31612345678',
}) => CallRecordWithoutContact(
  id: 'dummyId',
  callType: callType,
  callDirection: Direction.inbound,
  answered: true,
  answeredElsewhere: false,
  duration: const Duration(seconds: 5),
  date: DateTime.now(),
  caller: CallParty(
    name: 'CallerName',
    number: callerNumber,
    type: CallerType.other,
  ),
  destination: const CallParty(
    name: 'DestinationName',
    number: '241',
    type: CallerType.account,
  ),
);

ClientCallRecord _clientCallRecord({
  CallType callType = CallType.outside,
  Direction callDirection = Direction.inbound,
}) => ClientCallRecord(
  id: 'dummyId',
  callType: callType,
  callDirection: callDirection,
  answered: true,
  answeredElsewhere: false,
  duration: const Duration(seconds: 5),
  date: DateTime.now(),
  caller: const CallParty(
    name: 'CallerName',
    number: '+31612345678',
    type: CallerType.other,
  ),
  destination: const CallParty(
    name: 'DestinationName',
    number: '241',
    type: CallerType.account,
  ),
  didTargetColleague: false,
  didTargetLoggedInUser: true,
  wasInitiatedByColleague: false,
  wasInitiatedByLoggedInUser: false,
);

Contact _contact() => const Contact(
  givenName: 'Foo',
  middleName: 'Bar',
  familyName: 'Baz',
  chosenName: 'Fred',
  phoneNumbers: [Item(label: 'Mobile', value: '+31612345678')],
  emails: [],
  identifier: '123',
  company: 'acme',
  avatarPath: null,
);
