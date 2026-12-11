import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/onboarding/two_factor_authentication_required.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/pages/login/login_page.dart';
import 'package:vialer/presentation/features/onboarding/pages/password_forgotten/password_forgotten_page.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../helpers.dart';

void main() {
  const email = 'jan@example.com';
  const password = 'secret1!';

  late MockAuthRepository auth;

  setUp(() async {
    await registerOnboardingDependencies();
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
  });

  Future<void> enterCredentials(
    WidgetTester tester, {
    String email = email,
    String password = password,
  }) async {
    await tester.enterText(find.byKey(LoginPage.keys.emailField), email);
    await tester.enterText(find.byKey(LoginPage.keys.passwordField), password);
  }

  Future<void> tapLogin(WidgetTester tester) async {
    await tester.tap(find.byKey(LoginPage.keys.loginButton));
    await tester.pumpAndSettle();
  }

  testWidgets('shows format errors without submitting', (tester) async {
    await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );

    await enterCredentials(tester, email: 'jan', password: 'abc');
    await tapLogin(tester);

    expect(
      find.text(
        'Check the email address: remove spaces and make sure @ and dots are '
        'in the right place.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The password is at least 6 characters long and contains at least one '
        'number or special character.',
      ),
      findsOneWidget,
    );
    verifyNever(auth.getUserFromCredentials(any));
  });

  testWidgets('only shows the email error for a valid password', (
    tester,
  ) async {
    await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );

    await enterCredentials(tester, email: 'jan');
    await tapLogin(tester);

    expect(find.textContaining('Check the email address'), findsOneWidget);
    expect(
      find.textContaining('The password is at least 6 characters'),
      findsNothing,
    );
  });

  testWidgets('shows an error for incorrect credentials', (tester) async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);
    final onboarding = await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );

    await enterCredentials(tester);
    await tapLogin(tester);

    expect(find.text('Incorrect credentials'), findsOneWidget);
    expect(onboarding.state.currentStep, OnboardingStep.login);
  });

  testWidgets('shows that it is logging in while waiting', (tester) async {
    final response = Completer<User?>();
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) => response.future);
    await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );

    await enterCredentials(tester);
    await tester.tap(find.byKey(LoginPage.keys.loginButton));
    await tester.pump();

    expect(find.text('Logging in'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget, reason: 'Only the title');

    // Tapping again while busy must not log in twice.
    await tester.tap(find.byKey(LoginPage.keys.loginButton));
    await tester.pump();
    verify(auth.getUserFromCredentials(any)).called(1);

    response.complete(null);
    await tester.pumpAndSettle();
  });

  testWidgets('continues with the next step after logging in', (tester) async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => TestFactory.user());
    final onboarding = await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );

    await enterCredentials(tester);
    await tapLogin(tester);

    verify(
      auth.getUserFromCredentials(
        const UserProvidedCredentials(email: email, password: password),
      ),
    ).called(1);
    expect(onboarding.state.currentStep, OnboardingStep.mobileNumber);
    // Lets the login tracking finish its artificial delay.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('continues to two-factor with the entered credentials', (
    tester,
  ) async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => throw TwoFactorAuthenticationRequiredException());
    final onboarding = await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );

    await enterCredentials(tester);
    await tapLogin(tester);

    expect(
      onboarding.state.currentStep,
      OnboardingStep.twoFactorAuthentication,
    );
    expect(onboarding.state.email, email);
    expect(onboarding.state.password, password);
  });

  testWidgets('cannot log in without a connection', (tester) async {
    final connectivity =
        dependencyLocator<ConnectivityRepository>()
            as MockConnectivityRepository;
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.none);
    await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );
    await tester.pumpAndSettle();

    await enterCredentials(tester);
    await tapLogin(tester);

    expect(find.text('No internet connection'), findsOneWidget);
    verifyNever(auth.getUserFromCredentials(any));
  });

  testWidgets('toggles whether the password is visible', (tester) async {
    await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );
    bool obscured() => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(LoginPage.keys.passwordField),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;

    expect(obscured(), isTrue);

    await tester.tap(find.byKey(LoginPage.keys.showPasswordButton));
    await tester.pumpAndSettle();
    expect(obscured(), isFalse);

    await tester.tap(find.byKey(LoginPage.keys.showPasswordButton));
    await tester.pumpAndSettle();
    expect(obscured(), isTrue);
  });

  testWidgets('opens password reset with the entered email', (tester) async {
    await tester.pumpOnboardingStep(
      const LoginPage(),
      step: OnboardingStep.login,
    );

    await enterCredentials(tester);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    final page = tester.widget<PasswordForgottenPage>(
      find.byType(PasswordForgottenPage),
    );
    expect(page.emailController.text, email);
  });
}
