import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/stop_voip.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'fake_middleware_registrar.dart';

void main() {
  late FakeMiddlewareRegistrar middleware;
  late MockVoipRepository voip;

  setUp(() {
    middleware = FakeMiddlewareRegistrar();
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
  });

  test('closes voip and unregisters the app account', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(
        appAccount: TestFactory.appAccount(sipUserId: '123456789'),
      ),
    );

    await StopVoipUseCase()();

    verify(voip.close()).called(1);
    expect(middleware.unregistered, [123456789]);
  });

  test('only closes voip for a user without an app account', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    await StopVoipUseCase()();

    verify(voip.close()).called(1);
    expect(middleware.unregistered, isEmpty);
  });

  test('does not unregister when closing voip fails', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(appAccount: TestFactory.appAccount()),
    );
    when(voip.close()).thenAnswer((_) async => throw Exception('closing'));

    await expectLater(StopVoipUseCase()(), throwsException);

    expect(middleware.unregistered, isEmpty);
  });
}
