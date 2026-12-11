import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late StorageRepository storage;
  late DestinationRepository repository;

  setUp(() async {
    provideDummyResponses();
    service = MockVoipgridService();
    storage = await registerInMemoryStorage();
    repository = DestinationRepository(service);
  });

  group('updateDestinations', () {
    test('stores the destinations', () async {
      final destinations = [
        TestFactory.fixedDestination(),
        TestFactory.phoneAccount(),
      ];

      await repository.updateDestinations(destinations);

      expect(repository.availableDestinations, destinations);
      expect(storage.availableDestinations, destinations);
    });

    test('keeps the online status of known phone accounts', () async {
      storage.availableDestinations = [
        TestFactory.phoneAccount(id: 1, accountId: 100, isOnline: false),
      ];

      await repository.updateDestinations([
        TestFactory.phoneAccount(id: 1, accountId: 100, description: 'New'),
        TestFactory.phoneAccount(id: 2, accountId: 200),
      ]);

      final accounts = repository.availableDestinations.phoneAccounts;
      expect(accounts[0].description, 'New');
      expect(accounts[0].isOnline, isFalse);
      expect(accounts[1].isOnline, isTrue);
    });

    test('drops destinations that no longer exist', () async {
      storage.availableDestinations = [TestFactory.phoneAccount(id: 1)];

      await repository.updateDestinations([TestFactory.phoneAccount(id: 2)]);

      expect(
        repository.availableDestinations.map((d) => d.identifier),
        [2],
      );
    });
  });

  group('updateIsOnline', () {
    test('only updates phone accounts with the account id', () async {
      final fixed = TestFactory.fixedDestination(id: 100);
      storage.availableDestinations = [
        TestFactory.phoneAccount(id: 1, accountId: 100),
        TestFactory.phoneAccount(id: 2, accountId: 200),
        fixed,
      ];

      await repository.updateIsOnline(100, false);

      final destinations = repository.availableDestinations;
      expect((destinations[0] as PhoneAccount).isOnline, isFalse);
      expect((destinations[1] as PhoneAccount).isOnline, isTrue);
      expect(destinations[2], fixed);
    });

    test('sets an account back online', () async {
      storage.availableDestinations = [
        TestFactory.phoneAccount(accountId: 100, isOnline: false),
      ];

      await repository.updateIsOnline(100, true);

      expect(repository.availableDestinations.single.isOnline, isTrue);
    });
  });

  group('setDestination', () {
    setUp(() => repository.selectedUserDestinationId = 555);

    void stubSuccess() => when(
      service.setAvailability(any, any),
    ).thenAnswer((_) async => successResponse(<String, dynamic>{}));

    test('selects a phone account by its id', () async {
      stubSuccess();

      final result = await repository.setDestination(
        TestFactory.phoneAccount(id: 12, accountId: 999),
      );

      expect(result, isTrue);
      verify(service.setAvailability('555', {'phoneaccount': '12'}));
    });

    test('selects a fixed destination by its id', () async {
      stubSuccess();

      await repository.setDestination(TestFactory.fixedDestination(id: 34));

      verify(service.setAvailability('555', {'fixeddestination': '34'}));
    });

    test('clears the destination for not available', () async {
      stubSuccess();

      await repository.setDestination(const Destination.notAvailable());

      verify(service.setAvailability('555', {}));
    });

    test('returns false when the request fails', () async {
      when(
        service.setAvailability(any, any),
      ).thenAnswer((_) async => errorResponse(400));

      expect(
        await repository.setDestination(TestFactory.fixedDestination()),
        isFalse,
      );
    });
  });

  group('asDestination', () {
    test('maps -1 to not available', () {
      expect((-1).asDestination(), const Destination.notAvailable());
    });

    test('maps 0 to unknown', () {
      expect(0.asDestination(), const Destination.unknown());
    });

    test('finds a stored destination by its identifier', () {
      final fixed = TestFactory.fixedDestination(id: 34);
      storage.availableDestinations = [TestFactory.phoneAccount(id: 12), fixed];

      expect(34.asDestination(), fixed);
    });

    test('throws for an identifier that is not stored', () {
      expect(() => 99.asDestination(), throwsStateError);
    });
  });
}
