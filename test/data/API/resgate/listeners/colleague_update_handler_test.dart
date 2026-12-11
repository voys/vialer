import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/listeners/colleague_update_handler.dart';
import 'package:vialer/data/API/resgate/payloads/device.dart';
import 'package:vialer/data/API/resgate/payloads/user_availability_changed.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/events/colleague_list_did_change.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockStorageRepository storage;
  late MockColleaguesRepository repository;
  late List<EventBusEvent> events;

  final user = TestFactory.user(
    uuid: 'user-uuid',
    client: TestFactory.client(uuid: 'client-uuid'),
  );

  setUp(() {
    storage = MockStorageRepository();
    registerMock<StorageRepository>(storage);
    when(storage.user).thenReturn(user);
    repository = MockColleaguesRepository();
    registerMock<ColleaguesRepository>(repository);
    when(repository.getColleaguesFromCache()).thenReturn([]);
    when(repository.fetchColleagues(any)).thenAnswer((_) async => []);
    events = [];
    registerEventBus().stream.listen(events.add);
  });

  UserAvailabilityChangedPayload payload(
    String userUuid, {
    ColleagueAvailabilityStatus availability =
        ColleagueAvailabilityStatus.available,
    List<ColleagueContext> context = const [],
    int internalNumber = 245,
    ColleagueDestinationType? destinationType,
  }) => UserAvailabilityChangedPayload(
    userUuid: userUuid,
    hasLinkedDestinations: true,
    internalNumber: internalNumber,
    availability: availability,
    userStatus: availability,
    context: context,
    selectedDestinations: [
      if (destinationType != null)
        SelectedDestination(destinationId: 1, destinationType: destinationType),
    ],
  );

  ConnectedColleague colleague(String id, {String? name}) =>
      Colleague(id: id, name: name ?? id, context: const [])
          as ConnectedColleague;

  List<Colleague> lastBroadcast() =>
      events.whereType<ColleagueListDidChangeEvent>().last.colleagues;

  group('shouldHandle', () {
    test('handles payloads about colleagues', () {
      expect(ColleagueUpdateHandler().shouldHandle(payload('other')), isTrue);
    });

    test('ignores payloads about the logged in user', () {
      expect(
        ColleagueUpdateHandler().shouldHandle(payload('user-uuid')),
        isFalse,
      );
    });

    test('ignores payloads when nobody is logged in', () {
      when(storage.user).thenReturn(null);

      expect(ColleagueUpdateHandler().shouldHandle(payload('other')), isFalse);
    });

    test('ignores other payloads', () {
      expect(
        ColleagueUpdateHandler().shouldHandle(
          const DevicePayload(
            accountId: 1,
            isSipRegistered: true,
            hasAppRegistration: true,
            isOnline: true,
          ),
        ),
        isFalse,
      );
    });
  });

  group('resources', () {
    test('subscribes to the availability of the client', () {
      expect(
        ColleagueUpdateHandler().resourceToSubscribeTo,
        'availability.client.client-uuid',
      );
    });

    test('handles users of the client but not their devices', () {
      final regex = ColleagueUpdateHandler().resourceToHandle;
      const client = 'availability.client.client-uuid';

      expect(regex.hasMatch('$client.user.colleague-uuid'), isTrue);
      expect(regex.hasMatch('$client.user.colleague-uuid.device.1'), isFalse);
      expect(
        regex.hasMatch('availability.client.other-client.user.colleague-uuid'),
        isFalse,
      );
    });
  });

  group('handle', () {
    test('updates a cached colleague with the availability', () async {
      when(
        repository.getColleaguesFromCache(),
      ).thenReturn([colleague('a'), colleague('b')]);

      await ColleagueUpdateHandler().handle(
        payload(
          'b',
          availability: ColleagueAvailabilityStatus.busy,
          context: const [ColleagueContext.inCall()],
          internalNumber: 202,
          destinationType: ColleagueDestinationType.app,
        ),
      );
      await pumpEventQueue();

      final expected = [
        colleague('a'),
        const Colleague(
          id: 'b',
          name: 'b',
          context: [ColleagueContext.inCall()],
          status: ColleagueAvailabilityStatus.busy,
          destination: ColleagueDestination(
            number: '202',
            type: ColleagueDestinationType.app,
          ),
        ),
      ];
      expect(lastBroadcast(), expected);
      verify(repository.updateColleaguesCache(expected));
      verifyNever(repository.fetchColleagues(any));
    });

    test('uses no destination type without a selected destination', () async {
      when(repository.getColleaguesFromCache()).thenReturn([colleague('a')]);

      await ColleagueUpdateHandler().handle(payload('a'));
      await pumpEventQueue();

      final updated = lastBroadcast().single as ConnectedColleague;
      expect(updated.destination!.type, ColleagueDestinationType.none);
    });

    test('only reads the cache while it has no colleagues', () async {
      when(repository.getColleaguesFromCache()).thenReturn([colleague('a')]);
      final handler = ColleagueUpdateHandler();

      await handler.handle(payload('a'));
      await handler.handle(
        payload('a', availability: ColleagueAvailabilityStatus.offline),
      );
      await pumpEventQueue();

      verify(repository.getColleaguesFromCache()).called(1);
      expect(
        (lastBroadcast().single as ConnectedColleague).status,
        ColleagueAvailabilityStatus.offline,
      );
    });

    test('leaves unconnected voip accounts untouched', () async {
      final voipAccount = TestFactory.unconnectedVoipAccount(id: 'v');
      when(repository.getColleaguesFromCache()).thenReturn([voipAccount]);

      await ColleagueUpdateHandler().handle(
        payload('v', availability: ColleagueAvailabilityStatus.busy),
      );
      await pumpEventQueue();

      expect(lastBroadcast(), [voipAccount]);
    });

    test('fetches colleagues to find a new colleague', () async {
      when(repository.getColleaguesFromCache()).thenReturn([colleague('a')]);
      when(
        repository.fetchColleagues(any),
      ).thenAnswer((_) async => [colleague('a'), colleague('new')]);

      await ColleagueUpdateHandler().handle(
        payload('new', availability: ColleagueAvailabilityStatus.busy),
      );
      await pumpEventQueue();

      final updated =
          lastBroadcast().firstWhere((c) => c.id == 'new')
              as ConnectedColleague;
      expect(updated.status, ColleagueAvailabilityStatus.busy);
      expect(lastBroadcast().map((c) => c.id), containsAll(['a', 'new']));
    });

    test('removes deleted colleagues when fetching', () async {
      when(
        repository.getColleaguesFromCache(),
      ).thenReturn([colleague('deleted')]);
      when(
        repository.fetchColleagues(any),
      ).thenAnswer((_) async => [colleague('new')]);

      await ColleagueUpdateHandler().handle(payload('new'));
      await pumpEventQueue();

      expect(lastBroadcast().map((c) => c.id), ['new']);
    });

    test('gives up after one fetch when the colleague is unknown', () async {
      when(repository.getColleaguesFromCache()).thenReturn([colleague('a')]);
      when(
        repository.fetchColleagues(any),
      ).thenAnswer((_) async => [colleague('a')]);

      await ColleagueUpdateHandler().handle(payload('unknown'));
      await pumpEventQueue();

      verify(repository.fetchColleagues(user)).called(1);
      expect(events, isEmpty);
      verifyNever(repository.updateColleaguesCache(any));
    });
  });

  test('a refresh request replaces the colleagues with fetched ones', () async {
    when(repository.getColleaguesFromCache()).thenReturn([colleague('a')]);
    when(
      repository.fetchColleagues(any),
    ).thenAnswer((_) async => [colleague('b', name: 'Bob')]);
    final handler = ColleagueUpdateHandler();
    await handler.handle(payload('a'));

    await handler.onRefreshRequested();

    expect(handler.colleagues, [colleague('b', name: 'Bob')]);
  });

  test('does not fetch when nobody is logged in', () async {
    final handler = ColleagueUpdateHandler();
    when(storage.user).thenReturn(null);

    await handler.onRefreshRequested();

    verifyNever(repository.fetchColleagues(any));
    expect(handler.colleagues, isEmpty);
  });
}
