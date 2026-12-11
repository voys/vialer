import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';

import '../../../../test_factory.dart';

ConnectedColleague _colleague({
  ColleagueAvailabilityStatus? status,
  ColleagueDestinationType? destinationType,
}) => TestFactory.colleague(status: status).copyWith(
  destination: destinationType == null
      ? null
      : ColleagueDestination(number: '201', type: destinationType),
);

void main() {
  group('number', () {
    test('is the destination number of a connected colleague', () {
      final colleague = TestFactory.colleague(
        destination: const ColleagueDestination(
          number: '201',
          type: ColleagueDestinationType.app,
        ),
      );

      expect(colleague.number, '201');
    });

    test('is null for a connected colleague without destination', () {
      expect(_colleague().number, isNull);
    });

    test('is the number of an unconnected voip account', () {
      expect(TestFactory.unconnectedVoipAccount(number: '301').number, '301');
    });
  });

  group('mostRelevantContext', () {
    test('is the first context', () {
      final colleague = TestFactory.colleague(
        context: const [ColleagueContext.inCall(), ColleagueContext.ringing()],
      );

      expect(colleague.mostRelevantContext, const ColleagueContext.inCall());
    });

    test('is null without context', () {
      expect(TestFactory.colleague().mostRelevantContext, isNull);
    });

    test('is null for an unconnected voip account', () {
      expect(TestFactory.unconnectedVoipAccount().mostRelevantContext, isNull);
    });
  });

  group('isAvailableOnMobileAppOrFixedDestination', () {
    test('is true for an unknown status with an app or fixed destination', () {
      for (final type in [
        ColleagueDestinationType.app,
        ColleagueDestinationType.fixed,
      ]) {
        expect(
          _colleague(
            status: ColleagueAvailabilityStatus.unknown,
            destinationType: type,
          ).isAvailableOnMobileAppOrFixedDestination,
          isTrue,
          reason: '$type',
        );
      }
    });

    test('is false for an unknown status with another destination', () {
      for (final type in [
        ColleagueDestinationType.voipAccount,
        ColleagueDestinationType.none,
        null,
      ]) {
        expect(
          _colleague(
            status: ColleagueAvailabilityStatus.unknown,
            destinationType: type,
          ).isAvailableOnMobileAppOrFixedDestination,
          isFalse,
          reason: '$type',
        );
      }
    });

    test('is false for a known status', () {
      expect(
        _colleague(
          status: ColleagueAvailabilityStatus.available,
          destinationType: ColleagueDestinationType.app,
        ).isAvailableOnMobileAppOrFixedDestination,
        isFalse,
      );
    });

    test('is false for an unconnected voip account', () {
      expect(
        TestFactory.unconnectedVoipAccount()
            .isAvailableOnMobileAppOrFixedDestination,
        isFalse,
      );
    });
  });

  group('isOnline', () {
    test('is true for every status that means the colleague is reachable', () {
      for (final status in [
        ColleagueAvailabilityStatus.available,
        ColleagueAvailabilityStatus.availableForColleagues,
        ColleagueAvailabilityStatus.doNotDisturb,
        ColleagueAvailabilityStatus.busy,
      ]) {
        expect(_colleague(status: status).isOnline, isTrue, reason: '$status');
      }
    });

    test('is false when offline or without status', () {
      expect(
        _colleague(status: ColleagueAvailabilityStatus.offline).isOnline,
        isFalse,
      );
      expect(_colleague().isOnline, isFalse);
    });

    test('is true for an unknown status on the mobile app', () {
      expect(
        _colleague(
          status: ColleagueAvailabilityStatus.unknown,
          destinationType: ColleagueDestinationType.app,
        ).isOnline,
        isTrue,
      );
    });

    test('is false for an unknown status on a voip account', () {
      expect(
        _colleague(
          status: ColleagueAvailabilityStatus.unknown,
          destinationType: ColleagueDestinationType.voipAccount,
        ).isOnline,
        isFalse,
      );
    });

    test('is false for an unconnected voip account', () {
      expect(TestFactory.unconnectedVoipAccount().isOnline, isFalse);
    });
  });

  group('ColleagueContext.fromServerValue', () {
    test('maps the known server values', () {
      expect(
        ColleagueContext.fromServerValue('in_call'),
        const ColleagueContext.inCall(),
      );
      expect(
        ColleagueContext.fromServerValue('ringing'),
        const ColleagueContext.ringing(),
      );
    });

    test('is null for unknown or missing values', () {
      expect(ColleagueContext.fromServerValue('meeting'), isNull);
      expect(ColleagueContext.fromServerValue(''), isNull);
      expect(ColleagueContext.fromServerValue(null), isNull);
    });
  });

  test('round trips both kinds of colleague through JSON', () {
    final colleagues = [
      TestFactory.colleague(
        context: const [ColleagueContext.ringing()],
        status: ColleagueAvailabilityStatus.busy,
      ),
      TestFactory.colleague(status: null),
      TestFactory.unconnectedVoipAccount(),
    ];

    for (final colleague in colleagues) {
      expect(
        Colleague.fromJson(
          jsonDecode(jsonEncode(colleague)) as Map<String, dynamic>,
        ),
        colleague,
      );
    }
  });
}
