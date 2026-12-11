import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/call_records/mappers/call_record.dart';
import 'package:vialer/data/models/call_records/voipgrid_call_record.dart';

import '../../../../test_factory.dart';

final _startTime = DateTime.utc(2026, 11, 1, 9, 30);

VoipgridCallRecord _record({
  String type = 'external',
  String direction = 'incoming',
  CallRecordFromDetail? from,
  CallRecordToDetail? to,
}) => VoipgridCallRecord(
  id: 'record',
  type: type,
  answered: true,
  isAnsweredElsewhere: true,
  startTime: _startTime,
  direction: direction,
  durationInSeconds: 75,
  from:
      from ??
      const CallRecordFromDetail(
        type: 'other',
        phoneNumber: TestFactory.mobileNumber,
        dialedNumber: '0201234567',
      ),
  to:
      to ??
      const CallRecordToDetail(
        type: 'app',
        phoneNumber: '0201234567',
        voipAccount: CallRecordVoipAccount(
          id: 1,
          internalNumber: '201',
          description: 'Jan',
        ),
      ),
  summary: 'Summary',
);

void main() {
  group('toCallRecord', () {
    test('maps the plain fields', () {
      final record = _record().toCallRecord();

      expect(record, isA<CallRecordWithoutContact>());
      expect(record.id, 'record');
      expect(record.answered, isTrue);
      expect(record.answeredElsewhere, isTrue);
      expect(record.duration, const Duration(seconds: 75));
      expect(record.date, _startTime);
      expect(record.summary, 'Summary');
    });

    test('maps the call type', () {
      expect(
        _record(type: 'colleague_call').toCallRecord().callType,
        CallType.colleague,
      );
      expect(_record().toCallRecord().callType, CallType.outside);
    });

    test('maps the direction', () {
      expect(
        _record(direction: 'outgoing').toCallRecord().callDirection,
        Direction.outbound,
      );
      expect(_record().toCallRecord().callDirection, Direction.inbound);
      expect(
        _record(direction: 'unexpected').toCallRecord().callDirection,
        Direction.inbound,
      );
    });

    test('maps the caller and destination types', () {
      const types = {
        'webphone': CallerType.webphone,
        'app': CallerType.app,
        'account': CallerType.account,
        'other': CallerType.other,
        'unexpected': CallerType.other,
      };

      for (final MapEntry(key: type, value: callerType) in types.entries) {
        final record = _record(
          from: CallRecordFromDetail(
            type: type,
            phoneNumber: TestFactory.mobileNumber,
            dialedNumber: '',
          ),
          to: CallRecordToDetail(type: type, phoneNumber: '0201234567'),
        ).toCallRecord();

        expect(record.caller.type, callerType, reason: type);
        expect(record.destination.type, callerType, reason: type);
      }
    });

    group('caller', () {
      test('is the voip account', () {
        final record = _record(
          from: const CallRecordFromDetail(
            type: 'app',
            phoneNumber: '0201234567',
            dialedNumber: TestFactory.mobileNumber,
            callerName: 'Ignored',
            voipAccount: CallRecordVoipAccount(
              id: 1,
              internalNumber: '201',
              description: 'Jan',
            ),
          ),
        ).toCallRecord();

        expect(record.caller.name, 'Jan');
        expect(record.caller.number, '201');
      });

      test('is the caller name and phone number without voip account', () {
        final record = _record(
          from: const CallRecordFromDetail(
            type: 'other',
            phoneNumber: TestFactory.mobileNumber,
            dialedNumber: '0201234567',
            callerName: 'Piet',
          ),
        ).toCallRecord();

        expect(record.caller.name, 'Piet');
        expect(record.caller.number, TestFactory.mobileNumber);
      });

      test('has no name with an empty caller name', () {
        final record = _record(
          from: const CallRecordFromDetail(
            type: 'other',
            phoneNumber: TestFactory.mobileNumber,
            dialedNumber: '0201234567',
            callerName: '',
          ),
        ).toCallRecord();

        expect(record.caller.name, isNull);
        expect(record.caller.number, TestFactory.mobileNumber);
      });

      test('prefers the user internal number over any other number', () {
        final record = _record(
          from: const CallRecordFromDetail(
            type: 'app',
            phoneNumber: '0201234567',
            dialedNumber: TestFactory.mobileNumber,
            userInternalNumber: '205',
            voipAccount: CallRecordVoipAccount(
              id: 1,
              internalNumber: '201',
              description: 'Jan',
            ),
          ),
        ).toCallRecord();

        expect(record.caller.number, '205');
        expect(record.caller.name, 'Jan');
      });

      test('ignores a blank user internal number', () {
        final record = _record(
          from: const CallRecordFromDetail(
            type: 'other',
            phoneNumber: TestFactory.mobileNumber,
            dialedNumber: '',
            userInternalNumber: ' ',
          ),
        ).toCallRecord();

        expect(record.caller.number, TestFactory.mobileNumber);
      });
    });

    group('destination', () {
      test('is the voip account', () {
        final record = _record().toCallRecord();

        expect(record.destination.name, 'Jan');
        expect(record.destination.number, '201');
      });

      test('is the fixed destination without voip account', () {
        final record = _record(
          to: const CallRecordToDetail(
            type: 'other',
            phoneNumber: '0201234567',
            fixedDestination: CallRecordFixedDestination(
              id: 1,
              phoneNumber: TestFactory.mobileNumber,
              description: 'Mobile',
            ),
          ),
        ).toCallRecord();

        expect(record.destination.name, 'Mobile');
        expect(record.destination.number, TestFactory.mobileNumber);
      });

      test('is the phone number without voip account or fixed destination', () {
        final record = _record(
          to: const CallRecordToDetail(
            type: 'other',
            phoneNumber: '0201234567',
          ),
        ).toCallRecord();

        expect(record.destination.name, isNull);
        expect(record.destination.number, '0201234567');
      });
    });
  });

  group('toClientCallRecord', () {
    const ownAccount = CallRecordVoipAccount(id: 1, internalNumber: '201');
    const colleagueAccount = CallRecordVoipAccount(
      id: 2,
      internalNumber: '202',
    );

    VoipgridCallRecord clientRecord({
      CallRecordVoipAccount? fromAccount,
      CallRecordVoipAccount? toAccount,
    }) => _record(
      from: CallRecordFromDetail(
        type: 'app',
        phoneNumber: TestFactory.mobileNumber,
        dialedNumber: '',
        voipAccount: fromAccount,
      ),
      to: CallRecordToDetail(
        type: 'app',
        phoneNumber: '0201234567',
        voipAccount: toAccount,
      ),
    );

    test('a call from the user to a colleague', () {
      final record = clientRecord(
        fromAccount: ownAccount,
        toAccount: colleagueAccount,
      ).toClientCallRecord([1]);

      expect(record.wasInitiatedByLoggedInUser, isTrue);
      expect(record.wasInitiatedByColleague, isFalse);
      expect(record.didTargetLoggedInUser, isFalse);
      expect(record.didTargetColleague, isTrue);
    });

    test('a call from a colleague to the user', () {
      final record = clientRecord(
        fromAccount: colleagueAccount,
        toAccount: ownAccount,
      ).toClientCallRecord([1]);

      expect(record.wasInitiatedByLoggedInUser, isFalse);
      expect(record.wasInitiatedByColleague, isTrue);
      expect(record.didTargetLoggedInUser, isTrue);
      expect(record.didTargetColleague, isFalse);
    });

    test('a call between outside numbers involves no one', () {
      final record = clientRecord().toClientCallRecord([1]);

      expect(record.wasInitiatedByLoggedInUser, isFalse);
      expect(record.wasInitiatedByColleague, isFalse);
      expect(record.didTargetLoggedInUser, isFalse);
      expect(record.didTargetColleague, isFalse);
    });

    test('everyone is a colleague when the user has no phone accounts', () {
      final record = clientRecord(
        fromAccount: ownAccount,
        toAccount: colleagueAccount,
      ).toClientCallRecord([]);

      expect(record.wasInitiatedByColleague, isTrue);
      expect(record.didTargetColleague, isTrue);
    });

    test('maps the same base fields as toCallRecord', () {
      final voipgridRecord = clientRecord(toAccount: ownAccount);
      final client = voipgridRecord.toClientCallRecord([1]);
      final personal = voipgridRecord.toCallRecord();

      expect(client.id, personal.id);
      expect(client.callType, personal.callType);
      expect(client.callDirection, personal.callDirection);
      expect(client.duration, personal.duration);
      expect(client.date, personal.date);
      expect(client.caller, personal.caller);
      expect(client.destination, personal.destination);
      expect(client.summary, personal.summary);
    });
  });

  test('VoipgridCallRecord reads snake case JSON', () {
    final record = VoipgridCallRecord.fromJson({
      'id': 'record',
      'type': 'external',
      'answered': true,
      'is_answered_elsewhere': false,
      'start_time': '2026-11-01T09:30:00Z',
      'direction': 'incoming',
      'duration_in_seconds': 75,
      'from': {
        'type': 'other',
        'phone_number': TestFactory.mobileNumber,
        'dialed_number': '0201234567',
        'caller_name': 'Piet',
        'user_internal_number': null,
      },
      'to': {
        'type': 'app',
        'phone_number': '0201234567',
        'voip_account': {
          'id': 1,
          'internal_number': '201',
          'description': 'Jan',
          'outgoing_name': null,
          'outgoing_number': null,
        },
      },
    });

    expect(record.startTime, _startTime);
    expect(record.from.callerName, 'Piet');
    expect(record.to.voipAccount?.internalNumber, '201');
    expect(record.summary, isNull);
  });
}
