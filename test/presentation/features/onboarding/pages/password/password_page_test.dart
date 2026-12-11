import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/pages/password/password_page.dart';
import 'package:vialer/presentation/resources/messages.i18n.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../helpers.dart';

void main() {
  const email = 'jan@example.com';
  const currentPassword = 'old-secret1';
  const newPassword = 'new-secret2';

  late MockAuthRepository auth;

  setUp(() async {
    await registerOnboardingDependencies();
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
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
  });

  Future<void> changePassword(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(EditableText), password);
    await tester.pump();
    await tester.tap(find.text('SAVE PASSWORD'));
    await tester.pumpAndSettle();
    // Lets the login tracking finish its artificial delay.
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('explains the password requirements', (tester) async {
    await tester.pumpOnboardingStep(
      const PasswordPage(),
      step: OnboardingStep.password,
      email: email,
      password: currentPassword,
    );

    expect(find.text('Change your current password'), findsOneWidget);
    expect(
      find.text(const Messages().onboarding.password.requirements),
      findsOneWidget,
    );
  });

  testWidgets('does not submit a password that does not meet requirements', (
    tester,
  ) async {
    final onboarding = await tester.pumpOnboardingStep(
      const PasswordPage(),
      step: OnboardingStep.password,
      email: email,
      password: currentPassword,
    );

    await changePassword(tester, 'short');

    verifyNever(
      auth.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    );
    expect(onboarding.state.currentStep, OnboardingStep.password);
  });

  testWidgets('continues with the new password after changing it', (
    tester,
  ) async {
    final onboarding = await tester.pumpOnboardingStep(
      const PasswordPage(),
      step: OnboardingStep.password,
      email: email,
      password: currentPassword,
    );

    await changePassword(tester, newPassword);

    verify(
      auth.changePassword(
        email: email,
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    ).called(1);
    expect(onboarding.state.currentStep, OnboardingStep.welcome);
    expect(onboarding.state.password, newPassword);
  });

  testWidgets('shows an error when the password cannot be changed', (
    tester,
  ) async {
    when(
      auth.changePassword(
        email: anyNamed('email'),
        currentPassword: anyNamed('currentPassword'),
        newPassword: anyNamed('newPassword'),
      ),
    ).thenAnswer((_) async => throw Exception());
    final onboarding = await tester.pumpOnboardingStep(
      const PasswordPage(),
      step: OnboardingStep.password,
      email: email,
      password: currentPassword,
    );

    await changePassword(tester, newPassword);

    expect(find.text('Incorrect password'), findsOneWidget);
    expect(onboarding.state.currentStep, OnboardingStep.password);
  });

  testWidgets('toggles whether the password is visible', (tester) async {
    await tester.pumpOnboardingStep(
      const PasswordPage(),
      step: OnboardingStep.password,
      email: email,
      password: currentPassword,
    );
    bool obscured() =>
        tester.widget<EditableText>(find.byType(EditableText)).obscureText;

    expect(obscured(), isTrue);

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(obscured(), isFalse);
  });
}
