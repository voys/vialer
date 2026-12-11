import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/calling/voip/unregister_to_middleware.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'fake_middleware_registrar.dart';

void main() {
  late FakeMiddlewareRegistrar middleware;

  setUp(() => middleware = FakeMiddlewareRegistrar());

  test('unregisters the app account of the user', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(
        appAccount: TestFactory.appAccount(sipUserId: '123456789'),
      ),
    );

    await UnregisterToMiddlewareUseCase()();

    expect(middleware.unregistered, [123456789]);
  });

  test("unregisters the given app account instead of the user's", () async {
    await registerInMemoryStorage(
      user: TestFactory.user(
        appAccount: TestFactory.appAccount(sipUserId: '111111111'),
      ),
    );

    await UnregisterToMiddlewareUseCase()(
      appAccount: TestFactory.appAccount(sipUserId: '222222222'),
    );

    expect(middleware.unregistered, [222222222]);
  });

  test('unregisters a given app account for a user without one', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    await UnregisterToMiddlewareUseCase()(
      appAccount: TestFactory.appAccount(sipUserId: '333333333'),
    );

    expect(middleware.unregistered, [333333333]);
  });

  test('does nothing for a user without an app account', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    await UnregisterToMiddlewareUseCase()();

    expect(middleware.unregistered, isEmpty);
  });

  test('does nothing for a SIP user id that is not a number', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    await UnregisterToMiddlewareUseCase()(
      appAccount: TestFactory.appAccount(sipUserId: 'abc'),
    );

    expect(middleware.unregistered, isEmpty);
  });

  test('passes on a failure of the native registrar', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(appAccount: TestFactory.appAccount()),
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'dev.flutter.pigeon.vialer.MiddlewareRegistrar.unregister',
          null,
        );

    await expectLater(UnregisterToMiddlewareUseCase()(), throwsException);
  });
}
