import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/authentication/unauthorized_api_response.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/events/logged_in_user_was_refreshed.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/setting_changed.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voipgrid/rate_limit_reached_event.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/event/register_event_listeners.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../user/pigeon_host_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late EventBus eventBus;
  late MockMetricsRepository metrics;
  late MockVoipRepository voip;
  late StorageRepository storage;
  late User user;

  setUp(() async {
    eventBus = registerEventBus();
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    registerMock<ContactRepository>(MockContactRepository());
    final permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
    user = TestFactory.user();
    storage = await registerInMemoryStorage(user: user);
    storage.hasCompletedOnboarding = true;

    RegisterDomainEventListenersUseCase()();
  });

  Future<void> broadcast(EventBusEvent event) async {
    eventBus.broadcast(event);
    await pumpEventQueue();
  }

  test('logs out after an unauthorized profile response', () async {
    await broadcast(
      const UnauthorizedApiResponseEvent(
        url: 'https://partner.voipgrid.nl/api/permission/systemuser/profile/',
        statusCode: 401,
      ),
    );

    expect(storage.user, isNull);
  });

  test('tracks api calls that were rate limited', () async {
    await broadcast(
      RateLimitReachedEvent(
        url: '/api/cdr/record/',
        hitLimitAt: DateTime(2026),
      ),
    );

    verify(
      metrics.track('api-request-rate-limited', {'url': '/api/cdr/record/'}),
    );
  });

  test('identifies the user again when a setting changed', () async {
    await broadcast(
      const SettingChangedEvent(AppSetting.showClientCalls, false, true),
    );

    verify(metrics.identify(any, any));
  });

  test('handles an app account that was removed by a refresh', () async {
    mockPigeonHostApi('MiddlewareRegistrar.unregister');

    await broadcast(
      LoggedInUserWasRefreshed(
        previous: user.copyWith(appAccount: TestFactory.appAccount),
        current: user,
        tasksPerformed: const [],
        isFirstTime: false,
      ),
    );

    verify(metrics.track('app-account-removed'));
    verify(voip.close());
  });

  test(
    'ignores the app account when the user was fetched the first time',
    () async {
      await broadcast(
        LoggedInUserWasRefreshed(
          previous: user.copyWith(appAccount: TestFactory.appAccount),
          current: user,
          tasksPerformed: const [],
          isFirstTime: true,
        ),
      );

      verifyZeroInteractions(voip);
      verifyNever(metrics.track('app-account-removed'));
    },
  );
}
