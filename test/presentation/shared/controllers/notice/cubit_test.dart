import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/events/logged_in_user_was_refreshed.dart';
import 'package:vialer/data/models/user/permissions/permission.dart' as os;
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/notice/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../caller/caller_dependencies.dart';

void main() {
  late StorageRepository storage;
  late EventBus eventBus;
  late MockPermissionRepository permissions;
  late MockVoipRepository voip;
  late CallerCubit caller;

  User voipUser({Permissions permissions = const {}}) => TestFactory.user(
    appAccount: TestFactory.appAccount(),
    permissions: permissions,
  );

  setUp(() async {
    storage = await registerInMemoryStorage(user: voipUser());
    eventBus = registerEventBus();
    final dependencies = CallerDependencies()..register();
    permissions = dependencies.permissions;
    voip = dependencies.voip;
    caller = CallerCubit();
  });

  tearDown(() => caller.close());

  void stubStatus(os.Permission permission, PermissionStatus status) => when(
    permissions.getPermissionStatus(permission),
  ).thenAnswer((_) async => status);

  void stubRequest(os.Permission permission, PermissionStatus status) => when(
    permissions.requestPermission(permission),
  ).thenAnswer((_) async => status);

  Future<NoticeCubit> createCubit() async {
    final cubit = NoticeCubit(caller);
    await pumpEventQueue();
    return cubit;
  }

  group('NoticeState', () {
    test('only permission notices are permission notices', () {
      const permissionNotices = [
        NoticeState.microphonePermissionDeniedNotice(),
        NoticeState.phonePermissionDeniedNotice(),
        NoticeState.phoneAndMicrophonePermissionDeniedNotice(),
        NoticeState.bluetoothConnectPermissionDeniedNotice(),
        NoticeState.notificationsPermissionDeniedNotice(),
        NoticeState.ignoreBatteryOptimizationsPermissionDeniedNotice(),
      ];
      final otherNotices = [
        const NoticeState.noNotice(),
        const NoticeState.noticeDismissed(),
        const NoticeState.noGooglePlayServices(),
        const NoticeState.noAppAccountNotice(
          hasPermissionToChangeAppAccount: true,
        ),
        NoticeState.temporaryRedirectNotice(
          temporaryRedirect: TestFactory.temporaryRedirect(),
          canChangeTemporaryRedirect: true,
        ),
      ];

      for (final notice in permissionNotices) {
        expect(notice.isPermissionNotice, isTrue, reason: '$notice');
      }
      for (final notice in otherNotices) {
        expect(notice.isPermissionNotice, isFalse, reason: '$notice');
      }
    });

    test('shows anything but no notice or a dismissed one', () {
      expect(const NoticeState.noNotice().shouldShow, isFalse);
      expect(const NoticeState.noticeDismissed().shouldShow, isFalse);
      expect(const NoticeState.noGooglePlayServices().shouldShow, isTrue);
      expect(
        const NoticeState.phonePermissionDeniedNotice().shouldShow,
        isTrue,
      );
    });
  });

  group('check', () {
    test('shows no notice when everything is in order', () async {
      final cubit = await createCubit();

      expect(cubit.state, const NoNotice());

      await cubit.close();
    });

    test('combines denied phone and microphone permissions', () async {
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      stubStatus(os.Permission.microphone, PermissionStatus.permanentlyDenied);

      final cubit = await createCubit();

      expect(cubit.state, const PhoneAndMicrophonePermissionDeniedNotice());

      await cubit.close();
    });

    test('shows a denied phone permission', () async {
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      stubStatus(os.Permission.bluetooth, PermissionStatus.denied);

      final cubit = await createCubit();

      expect(cubit.state, const PhonePermissionDeniedNotice());

      await cubit.close();
    });

    test('shows a denied microphone permission', () async {
      stubStatus(os.Permission.microphone, PermissionStatus.restricted);
      stubStatus(os.Permission.bluetooth, PermissionStatus.denied);

      final cubit = await createCubit();

      expect(cubit.state, const MicrophonePermissionDeniedNotice());

      await cubit.close();
    });

    test('shows a denied bluetooth permission', () async {
      stubStatus(os.Permission.bluetooth, PermissionStatus.undetermined);
      stubStatus(
        os.Permission.ignoreBatteryOptimizations,
        PermissionStatus.denied,
      );

      final cubit = await createCubit();

      expect(cubit.state, const BluetoothConnectPermissionDeniedNotice());

      await cubit.close();
    });

    test('treats a limited permission as granted', () async {
      stubStatus(os.Permission.microphone, PermissionStatus.limited);

      final cubit = await createCubit();

      expect(cubit.state, const NoNotice());

      await cubit.close();
    });

    test('ignores the notifications permission off iOS', () async {
      stubStatus(os.Permission.notifications, PermissionStatus.denied);

      final cubit = await createCubit();

      expect(cubit.state, const NoNotice());
      verifyNever(permissions.getPermissionStatus(os.Permission.notifications));

      await cubit.close();
    });

    test('shows a missing app account', () async {
      storage.user = TestFactory.user(
        permissions: {Permission.canChangeAppAccount},
      );
      stubStatus(
        os.Permission.ignoreBatteryOptimizations,
        PermissionStatus.denied,
      );

      final cubit = await createCubit();

      expect(
        cubit.state,
        const NoAppAccountNotice(hasPermissionToChangeAppAccount: true),
      );

      await cubit.close();
    });

    test('shows whether the user may change the missing app account', () async {
      storage.user = TestFactory.user();

      final cubit = await createCubit();

      expect(
        cubit.state,
        const NoAppAccountNotice(hasPermissionToChangeAppAccount: false),
      );

      await cubit.close();
    });

    test('shows a missing app account before a temporary redirect', () async {
      storage.user = TestFactory.user(
        client: TestFactory.client().copyWith(
          currentTemporaryRedirect: TestFactory.temporaryRedirect,
        ),
      );

      final cubit = await createCubit();

      expect(cubit.state, isA<NoAppAccountNotice>());

      await cubit.close();
    });

    test('shows the current temporary redirect', () async {
      final redirect = TestFactory.temporaryRedirect();
      final user = voipUser(
        permissions: {Permission.canChangeTemporaryRedirect},
      );
      storage.user = user.copyWith(
        client: user.client.copyWith(currentTemporaryRedirect: () => redirect),
      );
      stubStatus(
        os.Permission.ignoreBatteryOptimizations,
        PermissionStatus.denied,
      );

      final cubit = await createCubit();

      expect(
        cubit.state,
        TemporaryRedirectNotice(
          temporaryRedirect: redirect,
          canChangeTemporaryRedirect: true,
        ),
      );

      await cubit.close();
    });

    test('shows a denied battery optimization permission last', () async {
      stubStatus(
        os.Permission.ignoreBatteryOptimizations,
        PermissionStatus.denied,
      );

      final cubit = await createCubit();

      expect(
        cubit.state,
        const IgnoreBatteryOptimizationsPermissionDeniedNotice(),
      );

      await cubit.close();
    });

    test('uses the given statuses instead of asking for them', () async {
      final cubit = await createCubit();
      clearInteractions(permissions);

      await cubit.check(
        microphoneStatus: PermissionStatus.denied,
        phoneStatus: PermissionStatus.granted,
        bluetoothStatus: PermissionStatus.granted,
        ignoreBatteryOptimization: PermissionStatus.granted,
      );

      expect(cubit.state, const MicrophonePermissionDeniedNotice());
      verifyNever(permissions.getPermissionStatus(any));

      await cubit.close();
    });

    test('does nothing once the user has logged out', () async {
      await storage.clear();

      final cubit = await createCubit();
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      await cubit.check();

      expect(cubit.state, const NoNotice());

      await cubit.close();
    });

    test('checks again when the temporary redirect changed', () async {
      final cubit = await createCubit();
      stubStatus(os.Permission.phone, PermissionStatus.denied);

      eventBus.broadcast(TemporaryRedirectDidChangeEvent());
      await pumpEventQueue();

      expect(cubit.state, const PhonePermissionDeniedNotice());

      await cubit.close();
    });

    test('checks again when the user was refreshed', () async {
      final cubit = await createCubit();
      final user = storage.user!;
      storage.user = TestFactory.user();

      eventBus.broadcast(
        LoggedInUserWasRefreshed(
          current: storage.user!,
          previous: user,
          tasksPerformed: const [],
          isFirstTime: false,
        ),
      );
      await pumpEventQueue();

      expect(cubit.state, isA<NoAppAccountNotice>());

      await cubit.close();
    });

    test('stops checking on events once closed', () async {
      final cubit = await createCubit();
      await cubit.close();
      clearInteractions(permissions);

      eventBus.broadcast(TemporaryRedirectDidChangeEvent());
      await pumpEventQueue();

      verifyNever(permissions.getPermissionStatus(any));
    });
  });

  group('dismiss', () {
    test('hides the notice', () async {
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      final cubit = await createCubit();

      cubit.dismiss();

      expect(cubit.state, const NoticeDismissed());
      expect(cubit.state.shouldShow, isFalse);

      await cubit.close();
    });

    test('keeps the notice hidden on later checks', () async {
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      final cubit = await createCubit();
      cubit.dismiss();

      await cubit.check();
      eventBus.broadcast(TemporaryRedirectDidChangeEvent());
      await pumpEventQueue();

      expect(cubit.state, const NoticeDismissed());

      await cubit.close();
    });
  });

  group('requestPermission', () {
    test('shows no notice once the permission was granted', () async {
      stubStatus(os.Permission.microphone, PermissionStatus.denied);
      final cubit = await createCubit();
      stubRequest(os.Permission.microphone, PermissionStatus.granted);

      await cubit.requestPermission([os.Permission.microphone]);

      expect(cubit.state, const NoNotice());
      verifyNever(permissions.openAppSettings());

      await cubit.close();
    });

    test('opens the app settings when the permission is denied', () async {
      stubStatus(os.Permission.microphone, PermissionStatus.denied);
      final cubit = await createCubit();
      stubRequest(
        os.Permission.microphone,
        PermissionStatus.permanentlyDenied,
      );

      await cubit.requestPermission([os.Permission.microphone]);

      verify(permissions.openAppSettings()).called(1);
      expect(cubit.state, const MicrophonePermissionDeniedNotice());

      await cubit.close();
    });

    test('lets the caller know when phone permission was granted', () async {
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      final cubit = await createCubit();
      stubRequest(os.Permission.phone, PermissionStatus.granted);

      await cubit.requestPermission([os.Permission.phone]);
      await pumpEventQueue();

      // Initializing the caller starts VoIP.
      verify(
        voip.initializeAndStart(
          user: anyNamed('user'),
          clientConfig: anyNamed('clientConfig'),
          brand: anyNamed('brand'),
          buildInfo: anyNamed('buildInfo'),
        ),
      ).called(1);

      await cubit.close();
    });

    test('requests the next permission while there is a notice', () async {
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      stubStatus(os.Permission.microphone, PermissionStatus.denied);
      final cubit = await createCubit();
      stubRequest(os.Permission.phone, PermissionStatus.granted);
      stubRequest(os.Permission.microphone, PermissionStatus.granted);
      stubStatus(os.Permission.phone, PermissionStatus.granted);

      await cubit.requestPermission([
        os.Permission.phone,
        os.Permission.microphone,
      ]);

      verify(permissions.requestPermission(os.Permission.phone)).called(1);
      verify(permissions.requestPermission(os.Permission.microphone)).called(1);
      expect(cubit.state, const NoNotice());

      await cubit.close();
    });

    test('stops requesting once there is no notice left', () async {
      stubStatus(os.Permission.phone, PermissionStatus.denied);
      final cubit = await createCubit();
      stubRequest(os.Permission.phone, PermissionStatus.granted);

      await cubit.requestPermission([
        os.Permission.phone,
        os.Permission.microphone,
      ]);

      verifyNever(permissions.requestPermission(os.Permission.microphone));

      await cubit.close();
    });
  });

  test('openAppSettings opens the app settings', () async {
    final cubit = await createCubit();

    await cubit.openAppSettings();

    verify(permissions.openAppSettings()).called(1);

    await cubit.close();
  });
}
