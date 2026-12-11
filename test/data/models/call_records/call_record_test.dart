import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/call_records/call_record.dart';

import '../../../test_factory.dart';

void main() {
  final caller = TestFactory.callParty(number: TestFactory.mobileNumber);
  final destination = TestFactory.callParty(
    number: '201',
    type: CallerType.app,
    name: 'Jan',
  );

  group('direction', () {
    test('is the call direction for an outside call', () {
      for (final direction in Direction.values) {
        final record = TestFactory.callRecord(callDirection: direction);

        expect(record.direction, direction);
      }
    });

    test('is inbound for an outbound colleague call to an app', () {
      final record = TestFactory.callRecord(
        callType: CallType.colleague,
        callDirection: Direction.outbound,
        destination: destination,
      );

      expect(record.direction, Direction.inbound);
      expect(record.isInbound, isTrue);
      expect(record.isOutbound, isFalse);
    });

    test('stays outbound for a colleague call to something else', () {
      final record = TestFactory.callRecord(
        callType: CallType.colleague,
        callDirection: Direction.outbound,
        destination: destination.copyWith(type: CallerType.account),
      );

      expect(record.direction, Direction.outbound);
    });

    test('stays outbound for an outside call to an app', () {
      final record = TestFactory.callRecord(
        callDirection: Direction.outbound,
        destination: destination,
      );

      expect(record.direction, Direction.outbound);
    });
  });

  group('third party', () {
    test('is the caller for an inbound call', () {
      final record = TestFactory.callRecord(
        caller: caller,
        destination: destination,
      );

      expect(record.thirdPartyNumber, caller.number);
      expect(record.thirdPartyName, caller.name);
    });

    test('is the destination for an outbound call', () {
      final record = TestFactory.callRecord(
        callDirection: Direction.outbound,
        caller: caller,
        destination: destination.copyWith(type: CallerType.other),
      );

      expect(record.thirdPartyNumber, '201');
      expect(record.thirdPartyName, 'Jan');
    });
  });

  test('wasMissed is the inverse of answered', () {
    expect(TestFactory.callRecord(answered: false).wasMissed, isTrue);
    expect(TestFactory.callRecord().wasMissed, isFalse);
  });

  group('isIncomingAndAnsweredElsewhere', () {
    test('is true for an inbound call answered elsewhere', () {
      expect(
        TestFactory.callRecord(
          answeredElsewhere: true,
        ).isIncomingAndAnsweredElsewhere,
        isTrue,
      );
    });

    test('is false for an outbound call answered elsewhere', () {
      expect(
        TestFactory.callRecord(
          callDirection: Direction.outbound,
          answeredElsewhere: true,
        ).isIncomingAndAnsweredElsewhere,
        isFalse,
      );
    });

    test('is false for an inbound call answered here', () {
      expect(
        TestFactory.callRecord().isIncomingAndAnsweredElsewhere,
        isFalse,
      );
    });
  });

  test('toString is the id and destination number', () {
    final record = TestFactory.callRecord(id: 'abc', destination: destination);

    expect(record.toString(), 'abc: 201');
  });

  group('withContact', () {
    test('keeps every field and adds the contact', () {
      final record = TestFactory.callRecord(summary: 'Summary');
      final contact = TestFactory.contact();

      final withContact = record.withContact(contact);

      expect(withContact.contact, contact);
      expect(withContact.id, record.id);
      expect(withContact.callType, record.callType);
      expect(withContact.callDirection, record.callDirection);
      expect(withContact.answered, record.answered);
      expect(withContact.answeredElsewhere, record.answeredElsewhere);
      expect(withContact.duration, record.duration);
      expect(withContact.date, record.date);
      expect(withContact.caller, record.caller);
      expect(withContact.destination, record.destination);
      expect(withContact.summary, 'Summary');
    });

    test('keeps every client field and adds both contacts', () {
      final record = TestFactory.clientCallRecord(
        didTargetColleague: true,
        wasInitiatedByLoggedInUser: true,
      );
      final callerContact = TestFactory.contact();
      final destinationContact = TestFactory.contact();

      final withContact = record.withContact(
        callerContact: callerContact,
        destinationContact: destinationContact,
      );

      expect(withContact.callerContact, callerContact);
      expect(withContact.destinationContact, destinationContact);
      expect(withContact.id, record.id);
      expect(withContact.caller, record.caller);
      expect(withContact.destination, record.destination);
      expect(withContact.didTargetColleague, isTrue);
      expect(withContact.didTargetLoggedInUser, isFalse);
      expect(withContact.wasInitiatedByColleague, isFalse);
      expect(withContact.wasInitiatedByLoggedInUser, isTrue);
    });
  });

  group('CallParty', () {
    test('label is the name when there is one', () {
      expect(TestFactory.callParty(name: 'Jan').label, 'Jan');
      expect(TestFactory.callParty(name: 'Jan').hasName, isTrue);
    });

    test('label is the number without a name', () {
      final party = TestFactory.callParty(
        number: TestFactory.mobileNumber,
      ).copyWith(name: null);

      expect(party.hasName, isFalse);
      expect(party.label, TestFactory.mobileNumber);
    });

    test('label is the number with an empty name', () {
      final party = TestFactory.callParty(
        number: TestFactory.mobileNumber,
        name: '',
      );

      expect(party.hasName, isFalse);
      expect(party.label, TestFactory.mobileNumber);
    });

    test('round trips through JSON', () {
      final party = TestFactory.callParty();

      expect(CallParty.fromJson(party.toJson()), party);
    });
  });
}
