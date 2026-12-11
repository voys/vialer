import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/onboarding/get_steps.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

// Tests run on the host, so these cover the steps outside Android.
void main() {
  late MockPermissionRepository permissions;

  setUp(() {
    permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
  });

  void respondWith(PermissionStatus Function(Permission) status) =>
      when(
        permissions.getPermissionStatus(any),
      ).thenAnswer(
        (invocation) async =>
            status(invocation.positionalArguments.first as Permission),
      );

  test('asks for every permission that was not granted', () async {
    respondWith((_) => PermissionStatus.denied);

    expect(await GetOnboardingStepsUseCase()(), [
      OnboardingStep.login,
      OnboardingStep.contactsPermission,
      OnboardingStep.microphonePermission,
      OnboardingStep.notificationPermission,
      OnboardingStep.welcome,
    ]);
  });

  test('skips permissions that were already granted', () async {
    respondWith(
      (permission) => permission == Permission.microphone
          ? PermissionStatus.granted
          : PermissionStatus.permanentlyDenied,
    );

    expect(await GetOnboardingStepsUseCase()(), [
      OnboardingStep.login,
      OnboardingStep.contactsPermission,
      OnboardingStep.notificationPermission,
      OnboardingStep.welcome,
    ]);
  });

  test('only logs in and welcomes when everything is granted', () async {
    respondWith(
      (permission) => permission == Permission.contacts
          ? PermissionStatus.limited
          : PermissionStatus.granted,
    );

    expect(await GetOnboardingStepsUseCase()(), [
      OnboardingStep.login,
      OnboardingStep.welcome,
    ]);
  });
}
