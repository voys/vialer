import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/voip/voip_not_allowed.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/domain/usecases/calling/voip/start_voip.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockVoipRepository voip;
  late MockRegisterToMiddlewareUseCase registerToMiddleware;
  final buildInfo = TestFactory.buildInfo();

  setUp(() {
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    registerToMiddleware = MockRegisterToMiddlewareUseCase();
    registerMock<RegisterToMiddlewareUseCase>(registerToMiddleware);
    registerMock<EnvRepository>(MockEnvRepository());
    final buildInfoRepository = MockBuildInfoRepository();
    registerMock<BuildInfoRepository>(buildInfoRepository);
    when(
      buildInfoRepository.getBuildInfo(
        mergeRequestNumber: anyNamed('mergeRequestNumber'),
        branch: anyNamed('branch'),
        tag: anyNamed('tag'),
      ),
    ).thenAnswer((_) async => buildInfo);
  });

  Future<User> setUpUser({bool withAppAccount = true}) async {
    final user = TestFactory.user(
      appAccount: withAppAccount ? TestFactory.appAccount() : null,
    );
    await registerInMemoryStorage(user: user);
    return user;
  }

  test('starts voip for the user and registers to the middleware', () async {
    final user = await setUpUser();

    await StartVoipUseCase()();

    final captured = verify(
      voip.initializeAndStart(
        user: captureAnyNamed('user'),
        clientConfig: captureAnyNamed('clientConfig'),
        brand: anyNamed('brand'),
        buildInfo: buildInfo,
      ),
    ).captured;
    expect((captured[0] as User).uuid, user.uuid);
    expect(
      (captured[1] as ClientVoipConfig).middlewareUrl,
      user.client.voip.middlewareUrl,
    );
    verify(registerToMiddleware()).called(1);
  });

  test('refuses to start for a user without an app account', () async {
    await setUpUser(withAppAccount: false);

    await expectLater(
      StartVoipUseCase()(),
      throwsA(isA<VoipNotAllowedException>()),
    );

    verifyNever(
      voip.initializeAndStart(
        user: anyNamed('user'),
        clientConfig: anyNamed('clientConfig'),
        brand: anyNamed('brand'),
        buildInfo: anyNamed('buildInfo'),
      ),
    );
    verifyNever(registerToMiddleware());
  });

  test('does not register to the middleware when starting fails', () async {
    await setUpUser();
    when(
      voip.initializeAndStart(
        user: anyNamed('user'),
        clientConfig: anyNamed('clientConfig'),
        brand: anyNamed('brand'),
        buildInfo: anyNamed('buildInfo'),
      ),
    ).thenAnswer((_) async => throw Exception('failed to start'));

    await expectLater(StartVoipUseCase()(), throwsException);

    verifyNever(registerToMiddleware());
  });
}
