import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/relations/availability/availability_status_repository.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/shared/controllers/caller/confirm/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
import '../caller_dependencies.dart';

void main() {
  const destination = TestFactory.mobileNumber;
  const regionNumber = '+31201234567';
  final outgoingNumber = TestFactory.outgoingNumber();

  late SettingsRepository settings;
  late CallerDependencies dependencies;
  late CallerCubit caller;

  setUp(() async {
    await registerInMemoryStorage(user: TestFactory.user());
    registerEventBus();
    dependencies = CallerDependencies()..register();
    registerMock<AuthRepository>(MockAuthRepository());
    registerMock<DestinationRepository>(MockDestinationRepository());
    registerMock<LoggingRepository>(MockLoggingRepository());
    registerMock<Resgate>(MockResgate());
    registerMock<UserAvailabilityStatusRepository>(
      MockUserAvailabilityStatusRepository(),
    );

    settings = dependencyLocator<SettingsRepository>();
    await settings.change(CallSetting.outgoingNumber, outgoingNumber);
    when(
      dependencies.callThrough.retrieveRegionNumber(
        any,
        user: anyNamed('user'),
      ),
    ).thenAnswer((_) async => regionNumber);

    caller = CallerCubit();
  });

  tearDown(() => caller.close());

  Future<ConfirmCubit> createCubit() async {
    final cubit = ConfirmCubit(caller, destination);
    await pumpEventQueue();
    return cubit;
  }

  test('starts out showing the stored outgoing number', () async {
    final cubit = ConfirmCubit(caller, destination);

    expect(
      cubit.state,
      ConfirmState(showConfirmPage: true, outgoingNumber: outgoingNumber),
    );

    await pumpEventQueue();
    await cubit.close();
  });

  test('shows the region number that will be called', () async {
    final cubit = await createCubit();

    expect(cubit.state.regionNumber, regionNumber);
    verify(
      dependencies.callThrough.retrieveRegionNumber(
        destination,
        user: anyNamed('user'),
      ),
    ).called(1);

    await cubit.close();
  });

  test('reuses a region number that was already retrieved', () async {
    when(dependencies.memoryStorage.regionNumber).thenReturn('+31107654321');

    final cubit = await createCubit();

    expect(cubit.state.regionNumber, '+31107654321');
    verifyNever(
      dependencies.callThrough.retrieveRegionNumber(
        any,
        user: anyNamed('user'),
      ),
    );

    await cubit.close();
  });

  group('updateShowPopupSetting', () {
    test('stores whether to keep showing the confirmation', () async {
      final cubit = await createCubit();

      await cubit.updateShowPopupSetting(false);

      expect(cubit.state.showConfirmPage, isFalse);
      expect(settings.get(AppSetting.showDialerConfirmPopup), isFalse);

      await cubit.updateShowPopupSetting(true);

      expect(cubit.state.showConfirmPage, isTrue);
      expect(settings.get(AppSetting.showDialerConfirmPopup), isTrue);

      await cubit.close();
    });
  });

  test('call starts the call-through call without asking again', () async {
    final cubit = await createCubit();

    await cubit.call(origin: CallOrigin.recents);

    expect(
      caller.state,
      const Calling(origin: CallOrigin.recents, voip: null),
    );
    verify(
      dependencies.callThrough(
        destination,
        regionNumber,
        user: anyNamed('user'),
      ),
    ).called(1);

    await cubit.close();
  });

  test('cancelling lets the caller call again', () async {
    await caller.call(destination, origin: CallOrigin.dialer);
    expect(caller.state, isA<ShowCallThroughConfirmPage>());
    final cubit = await createCubit();

    cubit.cancelCallThroughCall();

    expect(caller.state, const CanCall());

    await cubit.close();
  });
}
