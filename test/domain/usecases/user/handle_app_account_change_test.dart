import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/voipgrid/app_account.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/domain/usecases/user/handle_app_account_change.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import 'pigeon_host_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockVoipRepository voip;
  late MockMetricsRepository metrics;
  late MockRegisterToMiddlewareUseCase registerToMiddleware;
  late List<List<Object?>> unregistered;

  setUp(() {
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    registerToMiddleware = MockRegisterToMiddlewareUseCase();
    registerMock<RegisterToMiddlewareUseCase>(registerToMiddleware);
    registerMock<EnvRepository>(MockEnvRepository());
    final buildInfo = MockBuildInfoRepository();
    registerMock<BuildInfoRepository>(buildInfo);
    when(
      buildInfo.getBuildInfo(
        mergeRequestNumber: anyNamed('mergeRequestNumber'),
        branch: anyNamed('branch'),
        tag: anyNamed('tag'),
      ),
    ).thenAnswer((_) async => TestFactory.buildInfo());
    unregistered = mockPigeonHostApi('MiddlewareRegistrar.unregister');
  });

  Future<void> loginWith(AppAccount? appAccount) =>
      registerInMemoryStorage(user: TestFactory.user(appAccount: appAccount));

  void verifyVoipStarted() {
    verify(
      voip.initializeAndStart(
        user: anyNamed('user'),
        clientConfig: anyNamed('clientConfig'),
        brand: anyNamed('brand'),
        buildInfo: anyNamed('buildInfo'),
      ),
    );
    verify(registerToMiddleware());
  }

  test('does nothing when the app account did not change', () async {
    final appAccount = TestFactory.appAccount();
    await loginWith(appAccount);

    await HandleAppAccountChange()(previous: appAccount, current: appAccount);

    verifyZeroInteractions(voip);
    verifyZeroInteractions(metrics);
  });

  test('does nothing without any app account', () async {
    await loginWith(null);

    await HandleAppAccountChange()(previous: null, current: null);

    verifyZeroInteractions(voip);
  });

  test('starts voip when an app account was added', () async {
    final appAccount = TestFactory.appAccount();
    await loginWith(appAccount);

    await HandleAppAccountChange()(previous: null, current: appAccount);

    verify(metrics.track('app-account-added'));
    verifyVoipStarted();
    verifyNever(voip.close());
  });

  test('stops voip and unregisters when the app account was removed', () async {
    final previous = TestFactory.appAccount(sipUserId: '123456789');
    await loginWith(null);

    await HandleAppAccountChange()(previous: previous, current: null);

    verify(metrics.track('app-account-removed'));
    verify(voip.close());
    expect(unregistered, [
      [123456789],
    ]);
    verifyNever(registerToMiddleware());
  });

  test('restarts voip with a different app account', () async {
    final previous = TestFactory.appAccount(sipUserId: '111111111');
    final current = TestFactory.appAccount(sipUserId: '222222222');
    await loginWith(current);

    await HandleAppAccountChange()(previous: previous, current: current);

    verify(metrics.track('app-account-changed'));
    verify(voip.close());
    expect(unregistered, anyElement(equals([111111111])));
    verifyVoipStarted();
  });

  test('restarts voip when the password changed', () async {
    final previous = TestFactory.appAccount(password: 'old');
    final current = previous.copyWith(password: 'new');
    await loginWith(current);

    await HandleAppAccountChange()(previous: previous, current: current);

    verify(metrics.track('app-account-password-changed'));
    verify(voip.close());
    verifyVoipStarted();
  });

  test('ignores changes that do not affect the credentials', () async {
    final previous = TestFactory.appAccount();
    final current = previous.copyWith(useOpus: false, useEncryption: false);
    await loginWith(current);

    await HandleAppAccountChange()(previous: previous, current: current);

    verifyZeroInteractions(voip);
    verifyZeroInteractions(metrics);
    expect(unregistered, isEmpty);
  });
}
