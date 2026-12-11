import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/API/resgate/payloads/user_availability_changed.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';

void main() {
  Map<String, dynamic> payloadJson({
    String? availability = 'available',
    String? userStatus = 'available',
    List<dynamic> context = const [],
    Map<String, dynamic>? destination,
  }) => {
    'user_uuid': 'user-uuid',
    'has_linked_destinations': true,
    'internal_number': 201,
    'availability': availability,
    'user_status': userStatus,
    'context': context,
    'destination': destination,
  };

  test('parses a full payload', () {
    final payload = UserAvailabilityChangedPayload.fromJson(
      payloadJson(
        availability: 'busy',
        userStatus: 'do_not_disturb',
        context: ['in_call'],
        destination: {'portal_id': 12, 'type': 'voip_account'},
      ),
    );

    expect(
      payload,
      const UserAvailabilityChangedPayload(
        userUuid: 'user-uuid',
        hasLinkedDestinations: true,
        internalNumber: 201,
        availability: ColleagueAvailabilityStatus.busy,
        userStatus: ColleagueAvailabilityStatus.doNotDisturb,
        context: [ColleagueContext.inCall()],
        selectedDestinations: [
          SelectedDestination(
            destinationId: 12,
            destinationType: ColleagueDestinationType.voipAccount,
          ),
        ],
      ),
    );
    expect(payload.selectedDestination!.destinationId, 12);
  });

  group('availability', () {
    final values = {
      'available': ColleagueAvailabilityStatus.available,
      'available_for_colleagues':
          ColleagueAvailabilityStatus.availableForColleagues,
      'do_not_disturb': ColleagueAvailabilityStatus.doNotDisturb,
      'offline': ColleagueAvailabilityStatus.offline,
      'busy': ColleagueAvailabilityStatus.busy,
      'something_new': ColleagueAvailabilityStatus.unknown,
      null: ColleagueAvailabilityStatus.unknown,
    };

    for (final MapEntry(key: value, value: status) in values.entries) {
      test('maps $value to $status for both fields', () {
        final payload = UserAvailabilityChangedPayload.fromJson(
          payloadJson(availability: value, userStatus: value),
        );

        expect(payload.availability, status);
        expect(payload.userStatus, status);
      });
    }
  });

  test('keeps known context in order and drops unknown context', () {
    final payload = UserAvailabilityChangedPayload.fromJson(
      payloadJson(context: ['ringing', 'in_a_meeting', 'in_call', null]),
    );

    expect(payload.context, const [
      ColleagueContext.ringing(),
      ColleagueContext.inCall(),
    ]);
  });

  group('destination type', () {
    final types = {
      'app_account': ColleagueDestinationType.app,
      'voip_account': ColleagueDestinationType.voipAccount,
      'fixeddestination': ColleagueDestinationType.fixed,
      'webphone': ColleagueDestinationType.none,
    };

    for (final MapEntry(key: value, value: type) in types.entries) {
      test('maps $value to $type', () {
        final payload = UserAvailabilityChangedPayload.fromJson(
          payloadJson(destination: {'portal_id': 1, 'type': value}),
        );

        expect(payload.selectedDestination!.destinationType, type);
      });
    }
  });

  test('has no selected destination without a destination', () {
    final payload = UserAvailabilityChangedPayload.fromJson(payloadJson());

    expect(payload.selectedDestinations, isEmpty);
    expect(payload.selectedDestination, isNull);
  });

  test('serializes context back to server values', () {
    final payload = UserAvailabilityChangedPayload.fromJson(
      payloadJson(context: ['in_call', 'ringing']),
    );

    expect(payload.toJson()['context'], ['in_call', 'ringing']);
  });
}
