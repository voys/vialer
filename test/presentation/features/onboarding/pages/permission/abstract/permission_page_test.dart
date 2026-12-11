import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/features/onboarding/pages/info/info_page.dart';
import 'package:vialer/presentation/features/onboarding/pages/permission/abstract/permission_page.dart';

import '../../../../../../mocks.dart';
import '../../../helpers.dart';

void main() {
  late MockPermissionRepository permissions;
  late MockMetricsRepository metrics;
  late int timesGranted;

  setUp(() async {
    await registerOnboardingDependencies();
    permissions =
        dependencyLocator<PermissionRepository>() as MockPermissionRepository;
    metrics = dependencyLocator<MetricsRepository>() as MockMetricsRepository;
    when(
      permissions.requestPermission(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
    timesGranted = 0;
  });

  /// Pumps the contacts permission step with the microphone step after it.
  Future<OnboardingCubit> pumpPage(WidgetTester tester) async {
    final onboarding = await tester.pumpOnboardingStep(
      PermissionPage(
        icon: const Icon(Icons.contacts),
        title: 'Contacts permission',
        description: const Text('We need your contacts'),
        permission: Permission.contacts,
        onPermissionGranted: () => timesGranted++,
      ),
      step: OnboardingStep.contactsPermission,
    );
    onboarding.addStep(OnboardingStep.microphonePermission);
    // Lets the page finish focusing its header for screen readers.
    await tester.pump(const Duration(seconds: 1));
    return onboarding;
  }

  Future<void> tapContinue(WidgetTester tester) async {
    await tester.tap(find.byKey(InfoPage.keys.continueButton));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the title and description', (tester) async {
    await pumpPage(tester);

    expect(find.text('Contacts permission'), findsOneWidget);
    expect(find.text('We need your contacts'), findsOneWidget);
    expect(find.text('I UNDERSTAND'), findsOneWidget);
  });

  testWidgets('requests the permission and continues when granted', (
    tester,
  ) async {
    final onboarding = await pumpPage(tester);

    await tapContinue(tester);

    verify(permissions.requestPermission(Permission.contacts)).called(1);
    expect(onboarding.state.currentStep, OnboardingStep.microphonePermission);
    expect(timesGranted, 1);
    verify(
      metrics.track('permission', {'type': 'contacts', 'granted': true}),
    ).called(1);
  });

  testWidgets('treats limited access as granted', (tester) async {
    when(
      permissions.requestPermission(any),
    ).thenAnswer((_) async => PermissionStatus.limited);
    await pumpPage(tester);

    await tapContinue(tester);

    expect(timesGranted, 1);
  });

  testWidgets('continues without the permission when denied', (tester) async {
    when(
      permissions.requestPermission(any),
    ).thenAnswer((_) async => PermissionStatus.permanentlyDenied);
    final onboarding = await pumpPage(tester);

    await tapContinue(tester);

    expect(onboarding.state.currentStep, OnboardingStep.microphonePermission);
    expect(timesGranted, 0);
    verify(
      metrics.track('permission', {'type': 'contacts', 'granted': false}),
    ).called(1);
  });

  testWidgets('does not request permissions during integration tests', (
    tester,
  ) async {
    final env = dependencyLocator<EnvRepository>() as MockEnvRepository;
    when(env.inTest).thenReturn(true);
    final onboarding = await pumpPage(tester);

    await tapContinue(tester);

    verifyNever(permissions.requestPermission(any));
    expect(onboarding.state.currentStep, OnboardingStep.microphonePermission);
    expect(timesGranted, 1);
  });
}
