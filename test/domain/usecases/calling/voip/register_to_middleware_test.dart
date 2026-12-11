import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/voipgrid/app_account.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'fake_middleware_registrar.dart';

void main() {
  const pushToken = 'push-token';

  late FakeMiddlewareRegistrar middleware;
  late MockMetricsRepository metrics;
  late StorageRepository storage;

  Future<void> setUpUser({
    AppAccount? appAccount,
    String? token = pushToken,
  }) async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(appAccount: appAccount),
    );
    storage.pushToken = token;
  }

  setUp(() {
    middleware = FakeMiddlewareRegistrar();
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  Future<void> register() => RegisterToMiddlewareUseCase(storage)();

  test('registers the push token', () async {
    await setUpUser(appAccount: TestFactory.appAccount());

    await register();

    expect(middleware.registered, [pushToken]);
    expect(middleware.unregistered, isEmpty);
    verifyZeroInteractions(metrics);
  });

  test('unregisters instead when logged in somewhere else', () async {
    await setUpUser(
      appAccount: TestFactory.appAccount(sipUserId: '123456789'),
    );
    storage.isLoggedInSomewhereElse = true;

    await register();
    await pumpEventQueue();

    expect(middleware.registered, isEmpty);
    expect(middleware.unregistered, [123456789]);
  });

  test('registers when no longer logged in somewhere else', () async {
    await setUpUser(appAccount: TestFactory.appAccount());
    storage.isLoggedInSomewhereElse = false;

    await register();

    expect(middleware.registered, [pushToken]);
  });

  test('does not register without an app account', () async {
    await setUpUser();

    await register();

    expect(middleware.registered, isEmpty);
    verify(
      metrics.track('middleware-registration-not-possible-no-sip-user-id'),
    ).called(1);
  });

  test('does not register without a push token', () async {
    await setUpUser(appAccount: TestFactory.appAccount(), token: null);

    await register();

    expect(middleware.registered, isEmpty);
    verify(
      metrics.track('middleware-registration-not-possible-no-token'),
    ).called(1);
  });

  test('does not register when the user turned voip off', () async {
    await setUpUser(appAccount: TestFactory.appAccount());
    await dependencyLocator<SettingsRepository>().change(
      CallSetting.useVoip,
      false,
    );

    await register();

    expect(middleware.registered, isEmpty);
    verify(
      metrics.track('middleware-registration-not-possible-voip-not-enabled'),
    ).called(1);
  });

  test('does not register an app account with a blank SIP user id', () async {
    await setUpUser(appAccount: TestFactory.appAccount(sipUserId: ''));

    await register();

    expect(middleware.registered, isEmpty);
  });
}
