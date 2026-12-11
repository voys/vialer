import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/exceptions.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/features/onboarding/controllers/two_factor_authentication/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../helpers.dart';

void main() {
  const email = 'jan@example.com';
  const password = 'secret1!';
  const code = '123456';

  late MockAuthRepository auth;
  late OnboardingCubit onboarding;
  late TwoFactorAuthenticationCubit cubit;

  setUp(() async {
    await registerOnboardingDependencies();
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
    final permissions =
        dependencyLocator<PermissionRepository>() as MockPermissionRepository;
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);

    onboarding = OnboardingCubit(MockCallerCubit());
    await pumpEventQueue();
    onboarding
      ..addStep(OnboardingStep.twoFactorAuthentication)
      ..forward(email: email, password: password);
    cubit = TwoFactorAuthenticationCubit(onboarding);

    addTearDown(() async {
      await cubit.close();
      await onboarding.close();
    });
  });

  test('starts out without a submitted code', () {
    expect(cubit.state, const CodeNotSubmitted());
  });

  test('logs in with the code and the credentials from login', () async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => TestFactory.user());

    await cubit.attemptLoginWithTwoFactorCode(code);

    verify(
      auth.getUserFromCredentials(
        const UserProvidedCredentials(
          email: email,
          password: password,
          twoFactorCode: code,
        ),
      ),
    ).called(1);
  });

  test('accepts the code and adds the mobile number step', () async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => TestFactory.user());
    final states = <TwoFactorState>[];
    cubit.stream.listen(states.add);

    await cubit.attemptLoginWithTwoFactorCode(code);
    await pumpEventQueue();

    expect(states, [const AwaitingServerResponse(), const CodeAccepted()]);
    expect(onboarding.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.twoFactorAuthentication,
      OnboardingStep.mobileNumber,
      OnboardingStep.welcome,
    ]);
  });

  test('rejects the code when logging in fails', () async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);

    await cubit.attemptLoginWithTwoFactorCode(code);

    expect(cubit.state, const CodeRejected());
    expect(
      onboarding.state.allSteps,
      isNot(contains(OnboardingStep.mobileNumber)),
    );
  });

  test('asks for a new password when the portal requires it', () async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => throw NeedToChangePasswordException());

    await cubit.attemptLoginWithTwoFactorCode(code);

    expect(cubit.state, const PasswordChangeRequired());
    expect(onboarding.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.twoFactorAuthentication,
      OnboardingStep.password,
      OnboardingStep.welcome,
    ]);
  });

  test('rejects the code and rethrows on other exceptions', () async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => throw FailedToRetrieveUserException());

    await expectLater(
      cubit.attemptLoginWithTwoFactorCode(code),
      throwsA(isA<FailedToRetrieveUserException>()),
    );
    expect(cubit.state, const CodeRejected());
  });
}
