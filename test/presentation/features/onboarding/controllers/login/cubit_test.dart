import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/exceptions.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/onboarding/two_factor_authentication_required.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/features/onboarding/controllers/login/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../helpers.dart';

void main() {
  const email = 'jan@example.com';
  const password = 'secret1!';

  late StorageRepository storage;
  late MockAuthRepository auth;
  late OnboardingCubit onboarding;
  late LoginCubit cubit;

  setUp(() async {
    storage = await registerOnboardingDependencies();
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
    final permissions =
        dependencyLocator<PermissionRepository>() as MockPermissionRepository;
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);

    onboarding = OnboardingCubit(MockCallerCubit());
    await pumpEventQueue();
    cubit = LoginCubit(onboarding);

    addTearDown(() async {
      await cubit.close();
      await onboarding.close();
    });
  });

  test('starts out not logged in', () {
    expect(cubit.state, const NotLoggedIn());
  });

  group('does not submit', () {
    test('an email without a domain', () async {
      await cubit.login('jan', password);

      expect(
        cubit.state,
        const LoginNotSubmitted(
          hasValidEmailFormat: false,
          hasValidPasswordFormat: true,
        ),
      );
      verifyNever(auth.getUserFromCredentials(any));
    });

    test('a password that is too short', () async {
      await cubit.login(email, 'a1!');

      expect(
        cubit.state,
        const LoginNotSubmitted(
          hasValidEmailFormat: true,
          hasValidPasswordFormat: false,
        ),
      );
      verifyNever(auth.getUserFromCredentials(any));
    });

    test('a password with only letters', () async {
      await cubit.login(email, 'abcdefgh');

      expect(
        cubit.state,
        const LoginNotSubmitted(
          hasValidEmailFormat: true,
          hasValidPasswordFormat: false,
        ),
      );
    });

    test('empty credentials, reporting both as invalid', () async {
      await cubit.login('', '');

      expect(
        cubit.state,
        const LoginNotSubmitted(
          hasValidEmailFormat: false,
          hasValidPasswordFormat: false,
        ),
      );
    });
  });

  test('is logging in while waiting for the server', () async {
    final states = <LoginState>[];
    cubit.stream.listen(states.add);

    await cubit.login(email, password);

    expect(states.first, const LoggingIn());
  });

  test('sends the credentials the user entered', () async {
    await cubit.login(email, password);

    verify(
      auth.getUserFromCredentials(
        const UserProvidedCredentials(email: email, password: password),
      ),
    ).called(1);
  });

  test('fails when the credentials are rejected', () async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);

    await cubit.login(email, password);

    expect(cubit.state, const LoginFailed());
    expect(storage.user, isNull);
    expect(
      onboarding.state.allSteps,
      isNot(contains(OnboardingStep.mobileNumber)),
    );
  });

  test('logs in and adds the mobile number step', () async {
    final user = TestFactory.user();
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => user);

    await cubit.login(email, password);

    expect(cubit.state, const LoggedIn());
    expect(storage.user?.uuid, user.uuid);
    expect(onboarding.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.mobileNumber,
      OnboardingStep.welcome,
    ]);
  });

  test('asks for a two-factor code when the account requires it', () async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => throw TwoFactorAuthenticationRequiredException());

    await cubit.login(email, password);

    expect(cubit.state, const LoginRequiresTwoFactorCode());
    expect(onboarding.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.twoFactorAuthentication,
      OnboardingStep.welcome,
    ]);
  });

  test('asks for a new password when the portal requires it', () async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => throw NeedToChangePasswordException());

    await cubit.login(email, password);

    expect(cubit.state, const LoggedInAndNeedToChangePassword());
    expect(onboarding.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.password,
      OnboardingStep.welcome,
    ]);
  });

  test('hides the sign up link when the brand has no sign up url', () {
    // Tests run without dart-defines, so the brand has no sign up url.
    expect(cubit.shouldShowSignUpLink, isFalse);
  });
}
