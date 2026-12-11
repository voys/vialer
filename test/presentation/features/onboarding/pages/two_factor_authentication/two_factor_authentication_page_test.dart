import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/exceptions.dart';
import 'package:vialer/data/models/onboarding/login_credentials.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/pages/two_factor_authentication/two_factor_authentication_page.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../helpers.dart';

void main() {
  const email = 'jan@example.com';
  const password = 'secret1!';
  const wrongCode =
      'The (backup) code you entered is not correct or is no longer valid. '
      'Please check and try again.';

  late MockAuthRepository auth;

  setUp(() async {
    await registerOnboardingDependencies();
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
  });

  Future<void> enterCode(WidgetTester tester, String code) async {
    final fields = find.byType(EditableText);
    for (var i = 0; i < code.length; i++) {
      await tester.enterText(fields.at(i), code[i]);
    }
    await tester.pump();
  }

  List<String> fieldValues(WidgetTester tester) => tester
      .widgetList<EditableText>(find.byType(EditableText))
      .map((field) => field.controller.text)
      .toList();

  testWidgets('has a field for each of the six digits', (tester) async {
    await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    expect(find.text('Two-factor authentication'), findsOneWidget);
    expect(find.byType(EditableText), findsNWidgets(6));
  });

  testWidgets('does not submit an incomplete code', (tester) async {
    await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    await enterCode(tester, '12345');

    verifyNever(auth.getUserFromCredentials(any));
  });

  testWidgets('submits the code once all digits are entered', (tester) async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);
    await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    await enterCode(tester, '123456');
    await tester.pumpAndSettle();

    verify(
      auth.getUserFromCredentials(
        const UserProvidedCredentials(
          email: email,
          password: password,
          twoFactorCode: '123456',
        ),
      ),
    ).called(1);
  });

  testWidgets('clears the code and shows an error when rejected', (
    tester,
  ) async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);
    await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    await enterCode(tester, '123456');
    await tester.pumpAndSettle();

    expect(find.text(wrongCode), findsOneWidget);
    expect(fieldValues(tester), everyElement(isEmpty));
  });

  testWidgets('can retry the same code after it was rejected', (tester) async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);
    await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    await enterCode(tester, '123456');
    await tester.pumpAndSettle();
    await enterCode(tester, '123456');
    await tester.pumpAndSettle();

    verify(auth.getUserFromCredentials(any)).called(2);
  });

  testWidgets('shows success and continues after a second', (tester) async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => TestFactory.user());
    final onboarding = await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    await enterCode(tester, '123456');
    await tester.pump();
    await tester.pump();

    expect(find.text('Authentication completed'), findsOneWidget);
    expect(
      onboarding.state.currentStep,
      OnboardingStep.twoFactorAuthentication,
    );

    await tester.pump(const Duration(seconds: 1));
    expect(onboarding.state.currentStep, OnboardingStep.mobileNumber);
    // Lets the login tracking finish its artificial delay.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('continues to change the password when required', (
    tester,
  ) async {
    when(
      auth.getUserFromCredentials(any),
    ).thenAnswer((_) async => throw NeedToChangePasswordException());
    final onboarding = await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    await enterCode(tester, '123456');
    await tester.pumpAndSettle();

    expect(onboarding.state.currentStep, OnboardingStep.password);
  });

  testWidgets('pastes a code from the clipboard when the app resumes', (
    tester,
  ) async {
    when(auth.getUserFromCredentials(any)).thenAnswer((_) async => null);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, dynamic>{'text': '654321'}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    verify(
      auth.getUserFromCredentials(
        const UserProvidedCredentials(
          email: email,
          password: password,
          twoFactorCode: '654321',
        ),
      ),
    ).called(1);
  });

  testWidgets('ignores clipboard text that is not a code', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, dynamic>{'text': '12345a'}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpOnboardingStep(
      const TwoFactorAuthenticationPage(),
      step: OnboardingStep.twoFactorAuthentication,
      email: email,
      password: password,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(fieldValues(tester), everyElement(isEmpty));
    verifyNever(auth.getUserFromCredentials(any));
  });
}
