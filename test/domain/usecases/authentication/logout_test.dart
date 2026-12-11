import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/authentication/logout.dart';
import 'package:vialer/domain/usecases/authentication/user_was_logged_out.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../user/pigeon_host_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockVoipRepository voip;
  late StorageRepository storage;
  late User user;
  late List<EventBusEvent> events;

  setUp(() async {
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    events = [];
    registerEventBus().stream.listen(events.add);
    user = TestFactory.user();
    storage = await registerInMemoryStorage(user: user);
  });

  test('stops voip', () async {
    await Logout()();

    verify(voip.close());
  });

  test('unregisters the app account from the middleware', () async {
    final unregistered = mockPigeonHostApi('MiddlewareRegistrar.unregister');
    storage.user = TestFactory.user(
      appAccount: TestFactory.appAccount(sipUserId: '123456789'),
    );

    await Logout()();

    expect(unregistered, [
      [123456789],
    ]);
  });

  test('clears the user and everything stored for them', () async {
    storage
      ..logs = 'log'
      ..hasCompletedOnboarding = true
      ..isLoggedInSomewhereElse = true;
    await user.settings.change(
      CallSetting.mobileNumber,
      TestFactory.mobileNumber,
    );

    await Logout()();

    expect(storage.user, isNull);
    expect(storage.logs, isNull);
    expect(storage.hasCompletedOnboarding, isFalse);
    expect(storage.isLoggedInSomewhereElse, isNull);
    expect(user.settings.has(CallSetting.mobileNumber), isFalse);
  });

  test('keeps the push tokens of this device', () async {
    storage
      ..pushToken = 'push-token'
      ..remoteNotificationToken = 'remote-notification-token';

    await Logout()();

    expect(storage.pushToken, 'push-token');
    expect(storage.remoteNotificationToken, 'remote-notification-token');
  });

  test('keeps settings meant for the next session', () async {
    await user.settings.change(AppSetting.showClientCalls, true);

    await Logout()();

    expect(user.settings.get(AppSetting.showClientCalls), true);
  });

  test('broadcasts that the user was logged out', () async {
    await Logout()();
    await pumpEventQueue();

    expect(events, [const UserWasLoggedOutEvent()]);
  });
}
