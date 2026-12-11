import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/country.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/onboarding/country_repository.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/features/onboarding/controllers/mobile_number/country_field/cubit.dart';
import 'package:vialer/presentation/features/onboarding/pages/mobile_number/mobile_number_page.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../helpers.dart';

void main() {
  const invalidNumber = '+3161234';

  late MockAuthRepository auth;
  late MockPhoneNumberRepository phoneNumbers;

  setUp(() async {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    final storage = await registerOnboardingDependencies();
    storage.user = TestFactory.user();
    await dependencyLocator<SettingsRepository>().change(
      CallSetting.mobileNumber,
      TestFactory.mobileNumber,
    );
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
    when(auth.changeMobileNumber(any)).thenAnswer((_) async => true);
    phoneNumbers =
        dependencyLocator<PhoneNumberRepository>() as MockPhoneNumberRepository;
    when(
      phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
    ).thenAnswer(
      (invocation) async => TestFactory.validPhoneNumberResult(
        flat: invocation.positionalArguments.first as String,
      ),
    );
    when(
      phoneNumbers.validate(
        invalidNumber,
        acceptExtension: anyNamed('acceptExtension'),
      ),
    ).thenAnswer((_) async => const ValidationResult.invalid());
    final countries =
        dependencyLocator<CountryRepository>() as MockCountryRepository;
    when(countries.getCountries()).thenAnswer(
      (_) async => const [
        Country(name: 'Netherlands', isoCode: 'NL', callingCode: '31'),
      ],
    );
  });

  Future<OnboardingCubit> pumpPage(WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('country_codes'),
      (_) async => ['en', 'NL', <String, String>{}],
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('country_codes'),
        null,
      ),
    );
    final onboarding = await tester.pumpOnboardingStep(
      BlocProvider(
        create: (_) => CountriesCubit(),
        child: const MobileNumberPage(),
      ),
      step: OnboardingStep.mobileNumber,
    );
    await tester.pumpAndSettle();
    return onboarding;
  }

  String fieldText(WidgetTester tester) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(MobileNumberPage.keys.field),
          matching: find.byType(EditableText),
        ),
      )
      .controller
      .text;

  Future<void> enterNumber(WidgetTester tester, String number) async {
    await tester.enterText(find.byKey(MobileNumberPage.keys.field), number);
    await tester.pumpAndSettle();
  }

  Future<void> tapContinue(WidgetTester tester) async {
    await tester.tap(find.byKey(MobileNumberPage.keys.continueButton));
    await tester.pumpAndSettle();
  }

  testWidgets('is filled in with the current mobile number', (tester) async {
    await pumpPage(tester);

    expect(fieldText(tester), TestFactory.mobileNumber);
  });

  testWidgets('shows the country of the mobile number', (tester) async {
    await pumpPage(tester);

    expect(find.text('🇳🇱'), findsOneWidget);
  });

  testWidgets('continues after changing the mobile number', (tester) async {
    final onboarding = await pumpPage(tester);

    await enterNumber(tester, '+31687654321');
    await tapContinue(tester);

    verify(auth.changeMobileNumber('+31687654321')).called(1);
    expect(onboarding.state.currentStep, OnboardingStep.welcome);
  });

  testWidgets('continues without a mobile number', (tester) async {
    final onboarding = await pumpPage(tester);

    await enterNumber(tester, '');
    await tapContinue(tester);

    verifyNever(auth.changeMobileNumber(any));
    expect(onboarding.state.currentStep, OnboardingStep.welcome);
  });

  testWidgets('shows an error and cannot continue with an invalid number', (
    tester,
  ) async {
    final onboarding = await pumpPage(tester);

    await enterNumber(tester, invalidNumber);
    await tapContinue(tester);

    expect(
      find.text('Please enter the phone number similar to +31612345678'),
      findsOneWidget,
    );
    verifyNever(auth.changeMobileNumber(any));
    expect(onboarding.state.currentStep, OnboardingStep.mobileNumber);
  });

  testWidgets('stays and shows an error when the portal rejects it', (
    tester,
  ) async {
    when(auth.changeMobileNumber(any)).thenAnswer((_) async => false);
    final onboarding = await pumpPage(tester);

    await enterNumber(tester, '+31687654321');
    await tapContinue(tester);

    verify(auth.changeMobileNumber('+31687654321')).called(1);
    expect(
      find.text('Please enter the phone number similar to +31612345678'),
      findsOneWidget,
    );
    expect(onboarding.state.currentStep, OnboardingStep.mobileNumber);
  });
}
