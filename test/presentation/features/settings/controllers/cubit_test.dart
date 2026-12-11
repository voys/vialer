import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/events/logged_in_user_was_refreshed.dart';
import 'package:vialer/data/models/user/events/user_devices_changed.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/settings.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voipgrid/rate_limit_reached_event.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/relations/availability/availability_status_repository.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart'
    as voipgrid;
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/domain/usecases/user/settings/change_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../settings_test_helpers.dart';

void main() {
  late User user;
  late EventBus eventBus;
  late StorageRepository storage;
  late MockAuthRepository authRepository;
  late MockBuildInfoRepository buildInfoRepository;
  late MockConnectivityRepository connectivityRepository;
  late MockPermissionRepository permissionRepository;
  late MockVoipRepository voipRepository;
  late MockMetricsRepository metricsRepository;

  const buildInfo = BuildInfo(
    version: '7.0.0',
    packageName: 'com.voipgrid.vialer',
    isProduction: true,
  );

  Future<void> setUpDependencies({Settings settings = const {}}) async {
    user = await registerUserWithSettings(settings: settings);
    storage = dependencyLocator<StorageRepository>();
    eventBus = registerEventBus();
    authRepository = MockAuthRepository();
    buildInfoRepository = MockBuildInfoRepository();
    connectivityRepository = MockConnectivityRepository();
    permissionRepository = MockPermissionRepository();
    voipRepository = MockVoipRepository();
    metricsRepository = MockMetricsRepository();
    registerMock<AuthRepository>(authRepository);
    registerMock<BuildInfoRepository>(buildInfoRepository);
    registerMock<ConnectivityRepository>(connectivityRepository);
    registerMock<PermissionRepository>(permissionRepository);
    registerMock<VoipRepository>(voipRepository);
    registerMock<MetricsRepository>(metricsRepository);
    registerMock<EnvRepository>(MockEnvRepository());
    registerMock<LoggingRepository>(MockLoggingRepository());
    registerMock<ContactRepository>(MockContactRepository());
    registerMock<DestinationRepository>(MockDestinationRepository());
    registerMock<Resgate>(MockResgate());
    registerMock<RegisterToMiddlewareUseCase>(
      MockRegisterToMiddlewareUseCase(),
    );
    registerMock<UserAvailabilityStatusRepository>(
      MockUserAvailabilityStatusRepository(),
    );
    registerMock<voipgrid.UserPermissionsRepository>(
      MockUserPermissionsRepository(),
    );

    when(
      buildInfoRepository.getBuildInfo(
        mergeRequestNumber: anyNamed('mergeRequestNumber'),
        branch: anyNamed('branch'),
        tag: anyNamed('tag'),
      ),
    ).thenAnswer((_) async => buildInfo);
    when(
      permissionRepository.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.denied);
    when(
      connectivityRepository.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);
  }

  Future<SettingsCubit> createCubit() async {
    final cubit = SettingsCubit();
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  group('initial state', () {
    setUp(setUpDependencies);

    test('starts with the stored user', () {
      final cubit = SettingsCubit();
      addTearDown(cubit.close);

      expect(cubit.state.user.uuid, user.uuid);
      expect(cubit.state.buildInfo, isNull);
    });

    test('loads the build info', () async {
      final cubit = await createCubit();

      expect(cubit.state.buildInfo, buildInfo);
    });

    test('reflects a denied battery optimizations permission', () async {
      final cubit = await createCubit();

      expect(cubit.state.hasIgnoreBatteryOptimizationsPermission, isFalse);
      verify(
        permissionRepository.getPermissionStatus(
          Permission.ignoreBatteryOptimizations,
        ),
      );
    });

    test('reflects a granted battery optimizations permission', () async {
      when(
        permissionRepository.getPermissionStatus(
          Permission.ignoreBatteryOptimizations,
        ),
      ).thenAnswer((_) async => PermissionStatus.granted);

      final cubit = await createCubit();

      expect(cubit.state.hasIgnoreBatteryOptimizationsPermission, isTrue);
    });

    test('contains the stored destinations and recent numbers', () async {
      final destinations = [
        TestFactory.phoneAccount(),
        TestFactory.fixedDestination(),
      ];
      final recentNumbers = [TestFactory.outgoingNumber()];
      storage
        ..availableDestinations = destinations
        ..recentOutgoingNumbers = recentNumbers;

      final cubit = await createCubit();

      expect(cubit.state.availableDestinations, destinations);
      expect(cubit.state.recentOutgoingNumbers, recentNumbers);
    });

    test('has no destinations when none are stored', () async {
      final cubit = await createCubit();

      expect(cubit.state.availableDestinations, isEmpty);
    });

    test('is neither applying changes nor rate limited', () async {
      final cubit = await createCubit();

      expect(cubit.state.isApplyingChanges, isFalse);
      expect(cubit.state.isRateLimited, isFalse);
      expect(cubit.state.shouldAllowRemoteSettings, isTrue);
    });
  });

  test('shows unread feature announcements from the settings', () async {
    await setUpDependencies(
      settings: {AppSetting.hasUnreadFeatureAnnouncements: true},
    );

    final cubit = await createCubit();

    expect(cubit.state.hasUnreadFeatureAnnouncements, isTrue);
  });

  group('refresh', () {
    setUp(setUpDependencies);

    test('picks up a changed stored user', () async {
      final cubit = await createCubit();
      final refreshed = TestFactory.user();
      storage.user = refreshed;

      cubit.refresh();
      await pumpEventQueue();

      expect(cubit.state.user.uuid, refreshed.uuid);
    });

    test('keeps the last state once the user has logged out', () async {
      final cubit = await createCubit();
      final states = <SettingsState>[];
      cubit.stream.listen(states.add);
      await storage.clear();

      cubit.refresh();
      await pumpEventQueue();

      expect(states, isEmpty);
      expect(cubit.state.user.uuid, user.uuid);
    });
  });

  group('events', () {
    setUp(setUpDependencies);

    test('uses the user from a refresh event', () async {
      final cubit = await createCubit();
      final refreshed = TestFactory.user();

      eventBus.broadcast(
        LoggedInUserWasRefreshed(
          current: refreshed,
          previous: user,
          tasksPerformed: const [],
          isFirstTime: false,
        ),
      );
      await pumpEventQueue();

      expect(cubit.state.user.uuid, refreshed.uuid);
    });

    test('reloads the destinations when the devices change', () async {
      final cubit = await createCubit();
      final destinations = [TestFactory.phoneAccount()];
      storage.availableDestinations = destinations;

      eventBus.broadcast(UserDevicesChanged(destinations));
      await pumpEventQueue();

      expect(cubit.state.availableDestinations, destinations);
    });

    test('ignores events once closed', () async {
      final cubit = await createCubit();
      await cubit.close();
      storage.user = TestFactory.user();

      eventBus.broadcast(const UserDevicesChanged([]));
      await pumpEventQueue();

      expect(cubit.state.user.uuid, user.uuid);
    });
  });

  group('rate limiting', () {
    setUp(setUpDependencies);

    RateLimitReachedEvent rateLimitReached() => RateLimitReachedEvent(
      url: 'https://example.com',
      hitLimitAt: DateTime.now(),
    );

    // Closing is not awaited because the event bus lives outside the fake
    // async zone of the widget tester.
    Future<void> close(WidgetTester tester, SettingsCubit cubit) async {
      unawaited(cubit.close());
      await tester.pump();
    }

    testWidgets('disallows remote settings when the rate limit is hit', (
      tester,
    ) async {
      final cubit = SettingsCubit();
      await tester.pump();

      eventBus.broadcast(rateLimitReached());
      await tester.pump();

      expect(cubit.state.isRateLimited, isTrue);
      expect(cubit.state.shouldAllowRemoteSettings, isFalse);
      await close(tester, cubit);
    });

    testWidgets('allows remote settings again after a minute', (tester) async {
      final cubit = SettingsCubit();
      await tester.pump();

      eventBus.broadcast(rateLimitReached());
      await tester.pump(
        SettingsCubit.rateLimitDuration - const Duration(seconds: 1),
      );
      expect(cubit.state.isRateLimited, isTrue);

      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.isRateLimited, isFalse);
      expect(cubit.state.shouldAllowRemoteSettings, isTrue);
      await close(tester, cubit);
    });

    testWidgets('restarts the minute when the limit is hit again', (
      tester,
    ) async {
      final cubit = SettingsCubit();
      await tester.pump();

      eventBus.broadcast(rateLimitReached());
      await tester.pump(const Duration(seconds: 30));
      eventBus.broadcast(rateLimitReached());
      await tester.pump(const Duration(seconds: 45));
      expect(cubit.state.isRateLimited, isTrue);

      await tester.pump(const Duration(seconds: 15));
      expect(cubit.state.isRateLimited, isFalse);
      await close(tester, cubit);
    });

    // The tester fails the test when a timer is still pending at the end.
    testWidgets('stops the rate limit timer when closed', (tester) async {
      final cubit = SettingsCubit();
      await tester.pump();

      eventBus.broadcast(rateLimitReached());
      await tester.pump();

      await close(tester, cubit);
    });
  });

  group('canChangeRemoteSetting', () {
    setUp(setUpDependencies);

    void disconnect() => when(
      connectivityRepository.currentType,
    ).thenAnswer((_) async => ConnectivityType.none);

    for (final key in [
      CallSetting.availabilityStatus,
      CallSetting.destination,
      CallSetting.mobileNumber,
      CallSetting.outgoingNumber,
      CallSetting.useMobileNumberAsFallback,
    ]) {
      test('allows changing $key when connected', () async {
        final cubit = await createCubit();

        expect(await cubit.canChangeRemoteSetting(key), isTrue);
      });

      test('disallows changing $key without a connection', () async {
        disconnect();
        final cubit = await createCubit();

        expect(await cubit.canChangeRemoteSetting(key), isFalse);
      });
    }

    test('allows a local call setting without a connection', () async {
      disconnect();
      final cubit = await createCubit();

      expect(await cubit.canChangeRemoteSetting(CallSetting.useVoip), isTrue);
      expect(
        await cubit.canChangeRemoteSetting(CallSetting.usePhoneRingtone),
        isTrue,
      );
    });
  });

  group('canChangeRemoteSettings', () {
    setUp(setUpDependencies);

    test('allows an empty list of settings', () async {
      final cubit = await createCubit();

      expect(await cubit.canChangeRemoteSettings(const []), isTrue);
    });

    test('disallows the list when any setting is remote and offline', () async {
      when(
        connectivityRepository.currentType,
      ).thenAnswer((_) async => ConnectivityType.none);
      final cubit = await createCubit();

      expect(
        await cubit.canChangeRemoteSettings(const [
          CallSetting.useVoip,
          CallSetting.mobileNumber,
        ]),
        isFalse,
      );
    });

    test('allows a list of local call settings while offline', () async {
      when(
        connectivityRepository.currentType,
      ).thenAnswer((_) async => ConnectivityType.none);
      final cubit = await createCubit();

      expect(
        await cubit.canChangeRemoteSettings(const [
          CallSetting.useVoip,
          CallSetting.usePhoneRingtone,
        ]),
        isTrue,
      );
    });
  });

  group('changeSetting', () {
    setUp(
      () => setUpDependencies(settings: {CallSetting.mobileNumber: ''}),
    );

    test('stores a local setting and reports it changed', () async {
      final cubit = await createCubit();

      final result = await cubit.changeSetting(
        AppSetting.alwaysShowCallerNameInRecents,
        true,
      );

      expect(result, SettingChangeResult.changed);
      expect(
        user.settings.get(AppSetting.alwaysShowCallerNameInRecents),
        isTrue,
      );
    });

    test('applies changes while the setting is being changed', () async {
      final cubit = await createCubit();
      final states = <SettingsState>[];
      cubit.stream.listen(states.add);

      await cubit.changeSetting(AppSetting.showClientCalls, true);
      await pumpEventQueue();

      expect(states.first.isApplyingChanges, isTrue);
      expect(states.last.isApplyingChanges, isFalse);
    });

    test('tracks the change', () async {
      final cubit = await createCubit();

      await cubit.changeSetting(AppSetting.showClientCalls, true);

      verify(
        metricsRepository.trackSettingChange(
          AppSetting.showClientCalls,
          'true',
        ),
      );
    });

    test('changes the mobile number remotely', () async {
      when(
        authRepository.changeMobileNumber(TestFactory.mobileNumber),
      ).thenAnswer((_) async => true);
      final cubit = await createCubit();

      final result = await cubit.changeSetting(
        CallSetting.mobileNumber,
        TestFactory.mobileNumber,
      );

      expect(result, SettingChangeResult.changed);
      verify(authRepository.changeMobileNumber(TestFactory.mobileNumber));
    });

    test('reports a failed remote change', () async {
      when(
        authRepository.changeMobileNumber(any),
      ).thenAnswer((_) async => false);
      final cubit = await createCubit();

      final result = await cubit.changeSetting(
        CallSetting.mobileNumber,
        TestFactory.mobileNumber,
      );

      await pumpEventQueue();

      expect(result, SettingChangeResult.failed);
      expect(cubit.state.isApplyingChanges, isFalse);
    });

    test('refreshes the phone lib preferences for the ringtone', () async {
      final cubit = await createCubit();

      await cubit.changeSetting(CallSetting.usePhoneRingtone, true);

      verify(voipRepository.refreshPreferences(any));
    });

    test('does not emit refreshes while a remote change is ongoing', () async {
      final completer = Completer<bool>();
      when(
        authRepository.changeMobileNumber(any),
      ).thenAnswer((_) => completer.future);
      final cubit = await createCubit();
      final states = <SettingsState>[];
      cubit.stream.listen(states.add);

      final change = cubit.changeSetting(
        CallSetting.mobileNumber,
        TestFactory.mobileNumber,
      );
      await pumpEventQueue();
      eventBus.broadcast(const UserDevicesChanged([]));
      await pumpEventQueue();

      expect(states, hasLength(1));
      expect(cubit.state.isApplyingChanges, isTrue);
      expect(cubit.state.shouldAllowRemoteSettings, isFalse);

      completer.complete(true);
      await change;
      await pumpEventQueue();

      expect(cubit.state.isApplyingChanges, isFalse);
    });

    test(
      'still emits the rate limit while a remote change is ongoing',
      () async {
        final completer = Completer<bool>();
        when(
          authRepository.changeMobileNumber(any),
        ).thenAnswer((_) => completer.future);
        final cubit = await createCubit();

        final change = cubit.changeSetting(
          CallSetting.mobileNumber,
          TestFactory.mobileNumber,
        );
        await pumpEventQueue();
        eventBus.broadcast(
          RateLimitReachedEvent(url: '', hitLimitAt: DateTime.now()),
        );
        await pumpEventQueue();

        expect(cubit.state.isRateLimited, isTrue);
        expect(cubit.state.isApplyingChanges, isTrue);

        completer.complete(true);
        await change;
        await cubit.close();
      },
    );
  });

  group('changeSettings', () {
    setUp(setUpDependencies);

    test('changes every setting in order and returns each result', () async {
      final cubit = await createCubit();

      final results = await cubit.changeSettings({
        AppSetting.showClientCalls: true,
        AppSetting.alwaysShowCallerNameInRecents: true,
      });

      expect(results, [
        SettingChangeResult.changed,
        SettingChangeResult.changed,
      ]);
      expect(user.settings.get(AppSetting.showClientCalls), isTrue);
      expect(
        user.settings.get(AppSetting.alwaysShowCallerNameInRecents),
        isTrue,
      );
    });

    test('returns no results for no settings', () async {
      final cubit = await createCubit();

      expect(await cubit.changeSettings({}), isEmpty);
      await pumpEventQueue();
      expect(cubit.state.isApplyingChanges, isFalse);
    });
  });

  group('other actions', () {
    setUp(setUpDependencies);

    test('requests the battery optimizations permission', () async {
      final cubit = await createCubit();

      cubit.requestBatteryPermission();
      await pumpEventQueue();

      verify(
        permissionRepository.requestPermission(
          Permission.ignoreBatteryOptimizations,
        ),
      );
    });

    test('performs the echo cancellation calibration', () async {
      final cubit = await createCubit();

      await cubit.performEchoCancellationCalibration();

      verify(voipRepository.performEchoCancellationCalibration());
      verify(
        metricsRepository.track('echo-cancellation-calibration-performed'),
      );
    });

    test('hides opening hours without the permission', () async {
      final cubit = await createCubit();

      expect(cubit.shouldShowOpeningHoursBasic, isFalse);
    });

    test('shows opening hours with the permission', () async {
      storage.user = TestFactory.user(
        permissions: {voipgrid.Permission.canChangeOpeningHours},
      );
      final cubit = await createCubit();

      expect(cubit.shouldShowOpeningHoursBasic, isTrue);
    });
  });
}
