import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/listeners/logged_in_user_availability_changed_handler.dart';
import 'package:vialer/data/API/resgate/payloads/device.dart';
import 'package:vialer/data/API/resgate/payloads/user_availability_changed.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/events/logged_in_user_availability_changed.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/app_account_repository.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/details/user_details.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late StorageRepository storage;
  late MockDestinationRepository destinations;
  late MockUserDetailsRepository userDetails;
  late List<EventBusEvent> events;

  setUp(() async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(
        uuid: 'user-uuid',
        client: TestFactory.client(uuid: 'client-uuid'),
      ),
    );
    storage.hasCompletedOnboarding = true;
    destinations = MockDestinationRepository();
    registerMock<DestinationRepository>(destinations);
    userDetails = MockUserDetailsRepository();
    registerMock<UserDetailsRepository>(userDetails);
    registerMock<AppAccountRepository>(MockAppAccountRepository());
    registerMock<AuthRepository>(MockAuthRepository());
    events = [];
    registerEventBus().stream.listen(events.add);
  });

  int destinationSetting() =>
      dependencyLocator<SettingsRepository>().get(CallSetting.destination);

  UserAvailabilityChangedPayload payload({
    String userUuid = 'user-uuid',
    ColleagueAvailabilityStatus availability =
        ColleagueAvailabilityStatus.available,
    ColleagueAvailabilityStatus userStatus =
        ColleagueAvailabilityStatus.available,
    SelectedDestination? destination,
  }) => UserAvailabilityChangedPayload(
    userUuid: userUuid,
    hasLinkedDestinations: true,
    internalNumber: 201,
    availability: availability,
    userStatus: userStatus,
    context: const [],
    selectedDestinations: [?destination],
  );

  SelectedDestination selected(
    int id, [
    ColleagueDestinationType type = ColleagueDestinationType.voipAccount,
  ]) => SelectedDestination(destinationId: id, destinationType: type);

  group('shouldHandle', () {
    test('handles payloads about the logged in user', () {
      expect(
        LoggedInUserAvailabilityChangedHandler().shouldHandle(payload()),
        isTrue,
      );
    });

    test('ignores payloads about colleagues', () {
      expect(
        LoggedInUserAvailabilityChangedHandler().shouldHandle(
          payload(userUuid: 'colleague-uuid'),
        ),
        isFalse,
      );
    });

    test('ignores other payloads', () {
      expect(
        LoggedInUserAvailabilityChangedHandler().shouldHandle(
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
        LoggedInUserAvailabilityChangedHandler().resourceToSubscribeTo,
        'availability.client.client-uuid',
      );
    });

    test('only handles the resource of the logged in user', () {
      final regex = LoggedInUserAvailabilityChangedHandler().resourceToHandle;
      const client = 'availability.client.client-uuid';

      expect(regex.hasMatch('$client.user.user-uuid'), isTrue);
      expect(regex.hasMatch('$client.user.colleague-uuid'), isFalse);
      expect(regex.hasMatch('$client.user.user-uuid.device.1'), isFalse);
    });
  });

  group('handle', () {
    test('stores a known selected destination', () async {
      when(destinations.availableDestinations).thenReturn([
        TestFactory.phoneAccount(id: 11),
        TestFactory.phoneAccount(id: 12),
      ]);

      await LoggedInUserAvailabilityChangedHandler().handle(
        payload(destination: selected(12)),
      );
      await pumpEventQueue();

      expect(destinationSetting(), 12);
      verifyNever(userDetails.getUserDetails());
    });

    test('stores not available without a selected destination', () async {
      await LoggedInUserAvailabilityChangedHandler().handle(payload());
      await pumpEventQueue();

      expect(destinationSetting(), const Destination.notAvailable().identifier);
    });

    test('refreshes the user for an unknown destination', () async {
      when(destinations.availableDestinations).thenReturn([]);

      await LoggedInUserAvailabilityChangedHandler().handle(
        payload(destination: selected(99)),
      );
      await pumpEventQueue();

      verify(userDetails.getUserDetails());
      expect(destinationSetting(), const Destination.unknown().identifier);
    });

    test(
      'does not refresh for an unknown destination before onboarding',
      () async {
        storage.hasCompletedOnboarding = false;
        when(destinations.availableDestinations).thenReturn([]);

        await LoggedInUserAvailabilityChangedHandler().handle(
          payload(destination: selected(99)),
        );
        await pumpEventQueue();

        verifyNever(userDetails.getUserDetails());
      },
    );

    test('broadcasts the availability of the user', () async {
      final changed = payload(
        userStatus: ColleagueAvailabilityStatus.doNotDisturb,
      );

      await LoggedInUserAvailabilityChangedHandler().handle(changed);
      await pumpEventQueue();

      expect(
        events.whereType<LoggedInUserAvailabilityChanged>().single,
        LoggedInUserAvailabilityChanged(
          availability: changed,
          userAvailabilityStatus: UserAvailabilityStatus.doNotDisturb,
          isRingingDeviceOffline: false,
        ),
      );
    });

    group('maps the chosen status of the user', () {
      final statuses = {
        ColleagueAvailabilityStatus.available: UserAvailabilityStatus.online,
        ColleagueAvailabilityStatus.busy: UserAvailabilityStatus.online,
        ColleagueAvailabilityStatus.unknown: UserAvailabilityStatus.online,
        ColleagueAvailabilityStatus.offline: UserAvailabilityStatus.offline,
        ColleagueAvailabilityStatus.doNotDisturb:
            UserAvailabilityStatus.doNotDisturb,
        ColleagueAvailabilityStatus.availableForColleagues:
            UserAvailabilityStatus.availableForColleagues,
      };

      for (final MapEntry(key: from, value: to) in statuses.entries) {
        test('$from to $to', () async {
          await LoggedInUserAvailabilityChangedHandler().handle(
            payload(
              userStatus: from,
              availability: ColleagueAvailabilityStatus.offline,
            ),
          );
          await pumpEventQueue();

          expect(
            events
                .whereType<LoggedInUserAvailabilityChanged>()
                .single
                .userAvailabilityStatus,
            to,
          );
        });
      }
    });

    group('ringing device offline', () {
      Future<bool> isRingingDeviceOffline(
        UserAvailabilityChangedPayload payload,
      ) async {
        when(destinations.availableDestinations).thenReturn([
          TestFactory.phoneAccount(id: 12),
        ]);
        await LoggedInUserAvailabilityChangedHandler().handle(payload);
        await pumpEventQueue();
        return events
            .whereType<LoggedInUserAvailabilityChanged>()
            .single
            .isRingingDeviceOffline;
      }

      test('is true when the selected voip account is offline', () async {
        expect(
          await isRingingDeviceOffline(
            payload(
              availability: ColleagueAvailabilityStatus.offline,
              destination: selected(12),
            ),
          ),
          isTrue,
        );
      });

      test('is false when the user chose to be offline', () async {
        expect(
          await isRingingDeviceOffline(
            payload(
              availability: ColleagueAvailabilityStatus.offline,
              userStatus: ColleagueAvailabilityStatus.offline,
              destination: selected(12),
            ),
          ),
          isFalse,
        );
      });

      test('is false for a destination that is not a voip account', () async {
        expect(
          await isRingingDeviceOffline(
            payload(
              availability: ColleagueAvailabilityStatus.offline,
              destination: selected(12, ColleagueDestinationType.app),
            ),
          ),
          isFalse,
        );
      });

      test('is false while available', () async {
        expect(
          await isRingingDeviceOffline(payload(destination: selected(12))),
          isFalse,
        );
      });
    });
  });
}
