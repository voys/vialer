import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/exceptions.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/onboarding/two_factor_authentication_required.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/onboarding/login.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../user/refresh/user_refresh_repositories.dart';
import '../user/settings/change_setting_dependencies.dart';

void main() {
  late StorageRepository storage;
  late MockAuthRepository auth;
  late MockMetricsRepository metrics;
  late MockVoipRepository voip;
  late User user;

  const credentials = LoginCredentials.userProvided(
    email: 'user@example.com',
    password: 'secret1!',
  );

  setUp(() async {
    storage = await registerInMemoryStorage();
    registerEventBus();
    registerUserRefreshRepositories();
    registerChangeSettingDependencies();
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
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
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => user);
  });

  Map<String, dynamic> trackedLogin() =>
      verify(
            metrics.track('user-logged-in', captureAny),
          ).captured.single
          as Map<String, dynamic>;

  testWidgets('logs in and stores the user', (tester) async {
    expect(await LoginUseCase()(credentials: credentials), isTrue);
    await tester.pump(const Duration(seconds: 3));

    expect(storage.user!.uuid, user.uuid);
    verify(auth.getUserFromCredentials(credentials));
  });

  testWidgets('identifies the user before tracking the login', (
    tester,
  ) async {
    await LoginUseCase()(credentials: credentials);
    await tester.pump(const Duration(seconds: 1));

    verify(metrics.identify(any, any));
    verifyNever(metrics.track('user-logged-in', any));

    await tester.pump(const Duration(seconds: 2));

    expect(trackedLogin(), {
      'two-factor': false,
      'is-login-from-legacy-app': false,
      'is_ignoring_battery_optimizations': true,
    });
  });

  testWidgets('tracks that two-factor authentication was used', (
    tester,
  ) async {
    await LoginUseCase()(
      credentials: const LoginCredentials.userProvided(
        email: 'user@example.com',
        password: 'secret1!',
        twoFactorCode: '123456',
      ),
    );
    await tester.pump(const Duration(seconds: 3));

    expect(trackedLogin()['two-factor'], isTrue);
  });

  testWidgets('tracks a login from the legacy app', (tester) async {
    await LoginUseCase()(
      credentials: const LoginCredentials.importedFromLegacyApp(
        'token',
        'user@example.com',
      ),
    );
    await tester.pump(const Duration(seconds: 3));

    final properties = trackedLogin();
    expect(properties['is-login-from-legacy-app'], isTrue);
    expect(properties['two-factor'], isFalse);
  });

  testWidgets('restores settings from the previous session', (tester) async {
    await TestFactory.user().settings.change(
      CallSetting.usePhoneRingtone,
      true,
    );

    await LoginUseCase()(credentials: credentials);
    await tester.pump(const Duration(seconds: 3));

    verify(voip.refreshPreferences(any));
  });

  test('fails without tracking when the credentials are wrong', () async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);

    expect(await LoginUseCase()(credentials: credentials), isFalse);
    await pumpEventQueue();

    expect(storage.user, isNull);
    verifyZeroInteractions(metrics);
  });

  // The login screens rely on these reaching them to show the right step.
  test('lets two-factor authentication being required through', () {
    when(auth.getUserFromCredentials(any)).thenAnswer(
      (_) async => throw TwoFactorAuthenticationRequiredException(),
    );

    expect(
      LoginUseCase()(credentials: credentials),
      throwsA(isA<TwoFactorAuthenticationRequiredException>()),
    );
  });

  test('lets a required password change through', () {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => throw NeedToChangePasswordException());

    expect(
      LoginUseCase()(credentials: credentials),
      throwsA(isA<NeedToChangePasswordException>()),
    );
  });
}
