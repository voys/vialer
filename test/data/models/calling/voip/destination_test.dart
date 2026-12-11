import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  final appAccount = TestFactory.phoneAccount(id: 1, accountId: 101);
  final webphoneAccount = TestFactory.phoneAccount(id: 2, accountId: 102);
  final deskPhone = TestFactory.phoneAccount(id: 3, accountId: 103);
  final fixedDestination = TestFactory.fixedDestination(id: 4);

  final user = TestFactory.user(
    appAccountUrl: Uri.parse('https://example.com/phoneaccount/1/'),
    webphoneAccountId: '2',
  );

  final destinations = <Destination>[
    fixedDestination,
    deskPhone,
    webphoneAccount,
    appAccount,
  ];

  group('identifier', () {
    test('is 0 for unknown and -1 for not available', () {
      expect(const Destination.unknown().identifier, 0);
      expect(const Destination.notAvailable().identifier, -1);
    });

    test('is the id of a phone number or phone account', () {
      expect(fixedDestination.identifier, 4);
      expect(deskPhone.identifier, 3);
    });
  });

  group('isOnline', () {
    test('follows the phone account', () {
      expect(TestFactory.phoneAccount().isOnline, isTrue);
      expect(TestFactory.phoneAccount(isOnline: false).isOnline, isFalse);
    });

    test('is always true for other destinations', () {
      expect(const Destination.unknown().isOnline, isTrue);
      expect(const Destination.notAvailable().isOnline, isTrue);
      expect(fixedDestination.isOnline, isTrue);
    });
  });

  group('DestinationsList', () {
    test('phoneAccounts only contains phone accounts', () {
      expect(destinations.phoneAccounts, [
        deskPhone,
        webphoneAccount,
        appAccount,
      ]);
    });

    test('finds the app and webphone account of the user', () {
      expect(destinations.findAppAccountFor(user: user), appAccount);
      expect(destinations.findWebphoneAccountFor(user: user), webphoneAccount);
    });

    test('finds nothing for a user without app or webphone account', () {
      final other = TestFactory.user();

      expect(destinations.findAppAccountFor(user: other), isNull);
      expect(destinations.findWebphoneAccountFor(user: other), isNull);
    });

    test('withoutAccountsFor removes the app and webphone account', () {
      expect(destinations.withoutAccountsFor(user), [
        fixedDestination,
        deskPhone,
      ]);
    });

    test('withoutAccountsFor does not modify the original list', () {
      final original = [...destinations];

      destinations.withoutAccountsFor(user);

      expect(destinations, original);
    });

    test(
      'deskPhonesFor and fixedDestinationsFor exclude the user accounts',
      () {
        expect(destinations.deskPhonesFor(user: user), [deskPhone]);
        expect(destinations.fixedDestinationsFor(user: user), [
          fixedDestination,
        ]);
      },
    );

    group('findHighestPriorityDestinationFor', () {
      test('prefers the app account', () {
        expect(
          destinations.findHighestPriorityDestinationFor(user: user),
          appAccount,
        );
      });

      test('then the webphone account', () {
        expect(
          [
            fixedDestination,
            deskPhone,
            webphoneAccount,
          ].findHighestPriorityDestinationFor(user: user),
          webphoneAccount,
        );
      });

      test('then a desk phone', () {
        expect(
          [fixedDestination, deskPhone].findHighestPriorityDestinationFor(
            user: user,
          ),
          deskPhone,
        );
      });

      test('then a fixed destination', () {
        expect(
          <Destination>[
            fixedDestination,
          ].findHighestPriorityDestinationFor(user: user),
          fixedDestination,
        );
      });

      test('is null without destinations', () {
        expect(
          <Destination>[].findHighestPriorityDestinationFor(user: user),
          isNull,
        );
      });
    });
  });

  group('toDestinationObject', () {
    setUp(() {
      final repository = MockDestinationRepository();
      registerMock<DestinationRepository>(repository);
      when(repository.availableDestinations).thenReturn(destinations);
    });

    test('returns unknown and not available as is', () {
      expect(
        const Destination.unknown().toDestinationObject(),
        const Destination.unknown(),
      );
      expect(
        const Destination.notAvailable().toDestinationObject(),
        const Destination.notAvailable(),
      );
    });

    test('finds the stored phone account by account id', () {
      final stale = TestFactory.phoneAccount(
        id: deskPhone.id,
        description: deskPhone.description,
        accountId: deskPhone.accountId,
        internalNumber: deskPhone.internalNumber,
        isOnline: false,
      );

      expect(stale.toDestinationObject(), deskPhone);
    });

    test('finds the stored phone number by id', () {
      final stale = TestFactory.fixedDestination(id: fixedDestination.id);

      expect(stale.toDestinationObject(), fixedDestination);
    });
  });

  test('round trips every kind of destination through JSON', () {
    final all = [
      const Destination.unknown(),
      const Destination.notAvailable(),
      fixedDestination,
      TestFactory.phoneAccount(isOnline: false),
    ];

    for (final destination in all) {
      expect(
        Destination.fromJson(jsonDecode(jsonEncode(destination.toJson()))),
        destination,
      );
    }
  });
}
