import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/presentation/features/onboarding/pages/welcome/welocome_page.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../helpers.dart';

void main() {
  late StorageRepository storage;
  late MockCallerCubit caller;

  setUp(() async {
    storage = await registerOnboardingDependencies();
    storage.user = TestFactory.user(firstName: 'Jan');
    caller = MockCallerCubit();
  });

  String welcomeText(WidgetTester tester) =>
      tester.widget<RichText>(find.byType(RichText).first).text.toPlainText();

  testWidgets('welcomes the user by their first name', (tester) async {
    await tester.pumpOnboardingStep(
      const WelcomePage(),
      step: OnboardingStep.welcome,
      caller: caller,
    );

    expect(welcomeText(tester), 'Welcome to Vialer,\nJan');
    await tester.pump(const Duration(milliseconds: 1500));
  });

  testWidgets('welcomes without a name when there is no user', (tester) async {
    await storage.clear();
    await tester.pumpOnboardingStep(
      const WelcomePage(),
      step: OnboardingStep.welcome,
      caller: caller,
    );

    expect(welcomeText(tester), 'Welcome to Vialer,\n');
    await tester.pump(const Duration(milliseconds: 1500));
  });

  testWidgets('completes onboarding after a moment', (tester) async {
    final onboarding = await tester.pumpOnboardingStep(
      const WelcomePage(),
      step: OnboardingStep.welcome,
      caller: caller,
    );

    await tester.pump(const Duration(milliseconds: 1400));
    expect(onboarding.state.completed, isFalse);

    await tester.pump(const Duration(milliseconds: 100));
    expect(onboarding.state.completed, isTrue);
    verify(caller.initialize()).called(1);
  });

  testWidgets('does not continue when not on the welcome step', (
    tester,
  ) async {
    final onboarding = await tester.pumpOnboardingStep(
      const WelcomePage(),
      step: OnboardingStep.login,
      caller: caller,
    );

    await tester.pump(const Duration(seconds: 2));

    expect(onboarding.state.currentStep, OnboardingStep.login);
    expect(onboarding.state.completed, isFalse);
  });

  testWidgets(
    'completes onboarding once when the locale changes while waiting',
    (tester) async {
      final onboarding = await tester.pumpOnboardingStep(
        const WelcomePage(),
        step: OnboardingStep.welcome,
        caller: caller,
      );

      await tester.pumpLocalizedWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: onboarding),
            BlocProvider(create: (_) => ConnectivityCheckerCubit()),
          ],
          child: Provider<EdgeInsets>.value(
            value: const EdgeInsets.all(24),
            child: const WelcomePage(),
          ),
        ),
        locale: const Locale('nl'),
      );
      await tester.pump(const Duration(milliseconds: 1500));

      verify(caller.initialize()).called(1);
    },
  );
}
