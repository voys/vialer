import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/onboarding/two_factor_authentication_required.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/features/onboarding/controllers/password/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../helpers.dart';

void main() {
  const email = 'jan@example.com';
  const currentPassword = 'old-secret1';
  const newPassword = 'new-secret2';

  late MockAuthRepository auth;
  late OnboardingCubit onboarding;
  late PasswordCubit cubit;

  setUp(() async {
    await registerOnboardingDependencies();
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
    final permissions =
        dependencyLocator<PermissionRepository>() as MockPermissionRepository;
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      auth.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    ).thenAnswer((_) async => true);
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => TestFactory.user());

    onboarding = OnboardingCubit(MockCallerCubit());
    await pumpEventQueue();
    onboarding
      ..addStep(OnboardingStep.password)
      ..forward(email: email, password: currentPassword);
    cubit = PasswordCubit(onboarding);

    addTearDown(() async {
      await cubit.close();
      await onboarding.close();
    });
  });

  test('starts out not changed', () {
    expect(cubit.state, const PasswordNotChanged());
  });

  test('rejects a new password that does not meet the requirements', () async {
    await cubit.changePassword('short');

    expect(cubit.state, const PasswordNotAllowed());
    verifyNever(
      auth.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    );
  });

  test('changes the password using the credentials from login', () async {
    await cubit.changePassword(newPassword);

    verify(
      auth.changePassword(
        email: email,
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    ).called(1);
  });

  test('logs in with the new password after changing it', () async {
    await cubit.changePassword(newPassword);

    expect(cubit.state, const PasswordChanged());
    verify(
      auth.getUserFromCredentials(
        const UserProvidedCredentials(email: email, password: newPassword),
      ),
    ).called(1);
  });

  test('asks for a two-factor code when the account requires it', () async {
    when(
      auth.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    ).thenAnswer((_) async => throw TwoFactorAuthenticationRequiredException());

    await cubit.changePassword(newPassword);

    expect(cubit.state, const PasswordChangedButTwoFactorRequired());
    expect(onboarding.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.password,
      OnboardingStep.twoFactorAuthentication,
      OnboardingStep.welcome,
    ]);
  });

  test('is not allowed when changing the password throws', () async {
    when(
      auth.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    ).thenAnswer((_) async => throw Exception());

    await cubit.changePassword(newPassword);

    expect(cubit.state, const PasswordNotAllowed());
  });
}
