import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/payloads/user_availability_changed.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/events/logged_in_user_availability_changed.dart';
import 'package:vialer/data/models/user/events/logged_in_user_was_refreshed.dart';
import 'package:vialer/data/models/user/events/user_devices_changed.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/relations/availability/availability_status_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/user/settings/change_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';
import 'package:vialer/presentation/shared/controllers/user_availability_status_builder/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'cubit_test.mocks.dart';

@GenerateNiceMocks([MockSpec<SettingsCubit>()])
void main() {
  late User user;
  late StorageRepository storage;
  late EventBus eventBus;
  late MockResgate resgate;
  late MockDestinationRepository destinations;
  late MockUserAvailabilityStatusRepository availability;
  late MockSettingsCubit settings;
  late List<Destination> availableDestinations;

  setUp(() async {
    user = TestFactory.user();
    storage = await registerInMemoryStorage(user: user);
    eventBus = registerEventBus();
    resgate = MockResgate();
    destinations = MockDestinationRepository();
    availability = MockUserAvailabilityStatusRepository();
    settings = MockSettingsCubit();
    registerMock<Resgate>(resgate);
    registerMock<DestinationRepository>(destinations);
    registerMock<UserAvailabilityStatusRepository>(availability);

    availableDestinations = [
      TestFactory.phoneAccount(),
      TestFactory.fixedDestination(),
    ];
    when(resgate.isConnected).thenReturn(true);
    when(
      destinations.availableDestinations,
    ).thenAnswer((_) => availableDestinations);
    when(
      availability.getAvailabilityStatus(any),
    ).thenAnswer((_) async => UserAvailabilityStatus.doNotDisturb);
    when(
      settings.changeSetting(CallSetting.availabilityStatus, any),
    ).thenAnswer((_) async => SettingChangeResult.changed);
  });

  LoggedInUserAvailabilityChanged availabilityChanged(
    UserAvailabilityStatus status, {
    bool isRingingDeviceOffline = false,
  }) => LoggedInUserAvailabilityChanged(
    availability: UserAvailabilityChangedPayload(
      userUuid: user.uuid,
      hasLinkedDestinations: true,
      internalNumber: 201,
      availability: ColleagueAvailabilityStatus.available,
      userStatus: ColleagueAvailabilityStatus.available,
      context: const [],
    ),
    userAvailabilityStatus: status,
    isRingingDeviceOffline: isRingingDeviceOffline,
  );

  test('starts out offline', () async {
    final cubit = UserAvailabilityStatusCubit(settings);

    expect(
      cubit.state,
      const UserAvailabilityStatusState(UserAvailabilityStatus.offline),
    );

    await cubit.close();
  });

  group('with the websocket connected', () {
    test('only updates the destinations when no status is given', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      await cubit.check();

      expect(
        cubit.state,
        UserAvailabilityStatusState(
          UserAvailabilityStatus.offline,
          currentDestination: const Destination.unknown(),
          availableDestinations: availableDestinations,
        ),
      );
      verifyNever(availability.getAvailabilityStatus(any));

      await cubit.close();
    });

    test('shows the given status', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      await cubit.check(
        availability: UserAvailabilityStatus.availableForColleagues,
        isRingingDeviceOffline: true,
      );

      expect(
        cubit.state,
        UserAvailabilityStatusState(
          UserAvailabilityStatus.availableForColleagues,
          currentDestination: const Destination.unknown(),
          availableDestinations: availableDestinations,
          isRingingDeviceOffline: true,
        ),
      );

      await cubit.close();
    });

    test('shows the current destination of the user', () async {
      final destination = availableDestinations.first;
      await dependencyLocator<SettingsRepository>().change(
        CallSetting.destination,
        destination.identifier,
      );
      storage.availableDestinations = availableDestinations;

      final cubit = UserAvailabilityStatusCubit(settings);
      await cubit.check();

      expect(cubit.state.currentDestination, destination);

      await cubit.close();
    });

    test('follows availability changes from the websocket', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      eventBus.broadcast(
        availabilityChanged(
          UserAvailabilityStatus.doNotDisturb,
          isRingingDeviceOffline: true,
        ),
      );
      await pumpEventQueue();

      expect(cubit.state.status, UserAvailabilityStatus.doNotDisturb);
      expect(cubit.state.isRingingDeviceOffline, isTrue);

      await cubit.close();
    });

    test('updates the destinations when the user devices changed', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      eventBus.broadcast(UserDevicesChanged(availableDestinations));
      await pumpEventQueue();

      expect(cubit.state.availableDestinations, availableDestinations);

      await cubit.close();
    });

    test('updates the destinations when the user was refreshed', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      eventBus.broadcast(
        LoggedInUserWasRefreshed(
          current: user,
          previous: user,
          tasksPerformed: const [],
          isFirstTime: false,
        ),
      );
      await pumpEventQueue();

      expect(cubit.state.availableDestinations, availableDestinations);

      await cubit.close();
    });

    test('stops following events once closed', () async {
      final cubit = UserAvailabilityStatusCubit(settings);
      await cubit.close();

      eventBus.broadcast(availabilityChanged(UserAvailabilityStatus.online));
      await pumpEventQueue();

      expect(cubit.state.status, UserAvailabilityStatus.offline);
    });
  });

  group('with the websocket disconnected', () {
    setUp(() => when(resgate.isConnected).thenReturn(false));

    test('fetches the status from the server', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      await cubit.check();

      expect(cubit.state.status, UserAvailabilityStatus.doNotDisturb);
      verify(
        availability.getAvailabilityStatus(
          argThat(isA<User>().having((u) => u.uuid, 'uuid', user.uuid)),
        ),
      ).called(1);

      await cubit.close();
    });

    test('prefers the server status over the given one', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      await cubit.check(availability: UserAvailabilityStatus.online);

      expect(cubit.state.status, UserAvailabilityStatus.doNotDisturb);

      await cubit.close();
    });
  });

  group('changeAvailabilityStatus', () {
    test('changes the setting and shows the requested status', () async {
      final cubit = UserAvailabilityStatusCubit(settings);

      await cubit.changeAvailabilityStatus(
        UserAvailabilityStatus.availableForColleagues,
        availableDestinations,
      );

      verify(
        settings.changeSetting(
          CallSetting.availabilityStatus,
          UserAvailabilityStatus.availableForColleagues,
        ),
      ).called(1);
      expect(
        cubit.state.status,
        UserAvailabilityStatus.availableForColleagues,
      );

      await cubit.close();
    });

    test('keeps the old status when changing failed', () async {
      when(
        settings.changeSetting(CallSetting.availabilityStatus, any),
      ).thenAnswer((_) async => SettingChangeResult.failed);
      final cubit = UserAvailabilityStatusCubit(settings);
      await cubit.check(availability: UserAvailabilityStatus.online);

      await cubit.changeAvailabilityStatus(
        UserAvailabilityStatus.doNotDisturb,
        availableDestinations,
      );

      expect(cubit.state.status, UserAvailabilityStatus.online);

      await cubit.close();
    });
  });
}
