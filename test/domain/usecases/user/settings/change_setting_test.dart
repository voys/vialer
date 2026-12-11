import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/setting_changed.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/user/settings/change_setting.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../refresh/user_refresh_repositories.dart';
import 'change_setting_dependencies.dart';

void main() {
  late User user;
  late MockMetricsRepository metrics;
  late MockAuthRepository auth;
  late List<EventBusEvent> events;

  setUp(() async {
    user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    events = [];
    registerEventBus().stream.listen(events.add);
    registerChangeSettingDependencies();
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
  });

  test('stores the new value', () async {
    final result = await ChangeSettingUseCase()(
      AppSetting.showClientCalls,
      true,
    );

    expect(result, SettingChangeResult.changed);
    expect(user.settings.get(AppSetting.showClientCalls), true);
  });

  test('tracks the change', () async {
    await ChangeSettingUseCase()(AppSetting.showClientCalls, true);

    verify(metrics.trackSettingChange(AppSetting.showClientCalls, 'true'));
  });

  test('does not track the change when asked not to', () async {
    await ChangeSettingUseCase()(
      AppSetting.showClientCalls,
      true,
      track: false,
    );

    verifyNever(metrics.trackSettingChange<Object>(any, any));
  });

  test('broadcasts the previous and new value', () async {
    await ChangeSettingUseCase()(AppSetting.showClientCalls, true);
    await pumpEventQueue();

    final event = events.single as SettingChangedEvent;
    expect(event.key, AppSetting.showClientCalls);
    expect(event.oldValue, false);
    expect(event.newValue, true);
  });

  group('when the value did not change', () {
    setUp(
      () => user.settings.change(CallSetting.useMobileNumberAsFallback, true),
    );

    test('skips storing, tracking and broadcasting', () async {
      final result = await ChangeSettingUseCase()(
        CallSetting.useMobileNumberAsFallback,
        true,
      );
      await pumpEventQueue();

      expect(result, SettingChangeResult.changed);
      verifyNever(
        auth.setUseMobileNumberAsFallback(any, enable: anyNamed('enable')),
      );
      verifyNever(metrics.trackSettingChange<Object>(any, any));
      expect(events, isEmpty);
    });

    test('applies it anyway when forced', () async {
      when(
        auth.setUseMobileNumberAsFallback(any, enable: anyNamed('enable')),
      ).thenAnswer((_) async => true);

      await ChangeSettingUseCase()(
        CallSetting.useMobileNumberAsFallback,
        true,
        force: true,
      );
      await pumpEventQueue();

      verify(auth.setUseMobileNumberAsFallback(any, enable: true));
      expect(events, hasLength(1));
    });
  });

  group('with a listener for the setting', () {
    test('applies its side effects', () async {
      when(
        auth.setUseMobileNumberAsFallback(any, enable: anyNamed('enable')),
      ).thenAnswer((_) async => true);

      final result = await ChangeSettingUseCase()(
        CallSetting.useMobileNumberAsFallback,
        true,
      );

      expect(result, SettingChangeResult.changed);
      verify(auth.setUseMobileNumberAsFallback(any, enable: true));
      verifyNever(auth.getUserFromCredentials(any));
    });

    test('reports the failure and resyncs the user when it fails', () async {
      registerUserRefreshRepositories();
      registerMock<MetricsRepository>(metrics);
      when(
        auth.setUseMobileNumberAsFallback(any, enable: anyNamed('enable')),
      ).thenAnswer((_) async => false);

      final result = await ChangeSettingUseCase()(
        CallSetting.useMobileNumberAsFallback,
        true,
      );

      expect(result, SettingChangeResult.failed);
      expect(result.wasChanged, isFalse);
      verify(auth.getUserFromCredentials(null));
    });
  });
}
