import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';
import 'cubit_test.mocks.dart';

@GenerateNiceMocks([MockSpec<CallerCubit>()])
void main() {
  late MockStorageRepository storage;
  late MockPermissionRepository permissions;
  late MockCallerCubit caller;

  setUp(() {
    storage = MockStorageRepository();
    permissions = MockPermissionRepository();
    registerMock<StorageRepository>(storage);
    registerMock<PermissionRepository>(permissions);
    caller = MockCallerCubit();
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
  });

  Future<OnboardingCubit> createCubit() async {
    final cubit = OnboardingCubit(caller);
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  test('starts on the login step before the steps are known', () async {
    final cubit = OnboardingCubit(caller);
    addTearDown(cubit.close);

    expect(cubit.state.currentStep, OnboardingStep.login);
    expect(cubit.state.allSteps, [OnboardingStep.login]);
    expect(cubit.state.completed, isFalse);
    await pumpEventQueue();
  });

  test('only has login and welcome when every permission is granted', () async {
    final cubit = await createCubit();

    expect(cubit.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.welcome,
    ]);
    expect(cubit.state.currentStep, OnboardingStep.login);
  });

  test('adds a step for every permission that is not granted', () async {
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.denied);

    final cubit = await createCubit();

    // The phone, bluetooth and battery steps only exist on Android.
    expect(cubit.state.allSteps, [
      OnboardingStep.login,
      OnboardingStep.contactsPermission,
      OnboardingStep.microphonePermission,
      OnboardingStep.notificationPermission,
      OnboardingStep.welcome,
    ]);
  });

  group('forward', () {
    test('moves to the next step', () async {
      final cubit = await createCubit();

      cubit.forward();

      expect(cubit.state.currentStep, OnboardingStep.welcome);
      expect(cubit.state.completed, isFalse);
    });

    test('stores the email and password for later steps', () async {
      final cubit = await createCubit();

      cubit.forward(email: 'jan@example.com', password: 'secret1!');

      expect(cubit.state.email, 'jan@example.com');
      expect(cubit.state.password, 'secret1!');
    });

    test('completes onboarding after the last step', () async {
      final cubit = await createCubit();

      cubit
        ..forward()
        ..forward();

      expect(cubit.state.completed, isTrue);
      verify(storage.hasCompletedOnboarding = true).called(1);
      verify(caller.initialize()).called(1);
    });

    test('does not complete onboarding before the last step', () async {
      final cubit = await createCubit();

      cubit.forward();

      verifyNever(storage.hasCompletedOnboarding = any);
      verifyNever(caller.initialize());
    });
  });

  group('backward', () {
    test('moves to the previous step', () async {
      final cubit = await createCubit();

      cubit
        ..forward()
        ..backward();

      expect(cubit.state.currentStep, OnboardingStep.login);
    });

    test('stays on the first step', () async {
      final cubit = await createCubit();

      cubit.backward();

      expect(cubit.state.currentStep, OnboardingStep.login);
    });
  });

  group('addStep', () {
    test('inserts the step directly after the current step', () async {
      final cubit = await createCubit();

      cubit.addStep(OnboardingStep.password);

      expect(cubit.state.allSteps, [
        OnboardingStep.login,
        OnboardingStep.password,
        OnboardingStep.welcome,
      ]);
      expect(cubit.state.currentStep, OnboardingStep.login);
    });

    test('inserts after the last occurrence of a repeated step', () async {
      final cubit = await createCubit();

      cubit
        ..addStep(OnboardingStep.twoFactorAuthentication)
        ..forward()
        ..addStep(OnboardingStep.password)
        ..forward()
        ..addStep(OnboardingStep.twoFactorAuthentication)
        ..forward()
        ..forward();

      expect(cubit.state.allSteps, [
        OnboardingStep.login,
        OnboardingStep.twoFactorAuthentication,
        OnboardingStep.password,
        OnboardingStep.twoFactorAuthentication,
        OnboardingStep.welcome,
      ]);
      expect(cubit.state.currentStep, OnboardingStep.welcome);
    });

    test('adding the mobile number step puts it right after login', () async {
      final cubit = await createCubit();

      await cubit.addStepsBasedOnUserType();

      expect(cubit.state.allSteps, [
        OnboardingStep.login,
        OnboardingStep.mobileNumber,
        OnboardingStep.welcome,
      ]);
    });
  });
}
