import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/user/get_logged_in_user.dart';
import 'package:vialer/presentation/features/onboarding/controllers/mobile_number/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../helpers.dart';

void main() {
  const mobileNumber = TestFactory.mobileNumber;
  const otherMobileNumber = '+31687654321';

  late MockAuthRepository auth;
  late MockPhoneNumberRepository phoneNumbers;

  setUp(() async {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    final storage = await registerOnboardingDependencies();
    storage.user = TestFactory.user();
    auth = dependencyLocator<AuthRepository>() as MockAuthRepository;
    phoneNumbers = MockPhoneNumberRepository();
    registerMock<PhoneNumberRepository>(phoneNumbers);
    await dependencyLocator<SettingsRepository>().change(
      CallSetting.mobileNumber,
      mobileNumber,
    );
  });

  MobileNumberCubit createCubit() {
    final cubit = MobileNumberCubit();
    addTearDown(cubit.close);
    return cubit;
  }

  void validatesAs(
    String number,
    PhoneNumberType type, {
    String? flat,
    String? pretty,
  }) =>
      when(
        phoneNumbers.validate(
          number,
          acceptExtension: anyNamed('acceptExtension'),
        ),
      ).thenAnswer(
        (_) async => ValidationResult.valid(
          pretty: pretty ?? number,
          flat: flat ?? number,
          type: type,
          callingCode: '31',
          countryCode: 'NL',
          location: 'Nederland',
        ),
      );

  test('starts with the stored mobile number', () {
    expect(createCubit().state, const MobileNumberState(mobileNumber));
  });

  group('validate', () {
    test('accepts a valid mobile number', () async {
      validatesAs(otherMobileNumber, PhoneNumberType.mobile);
      final cubit = createCubit();

      await cubit.validate(otherMobileNumber);

      expect(cubit.state, const MobileNumberState(otherMobileNumber));
    });

    test('accepts an empty number without validating it', () async {
      final cubit = createCubit();

      await cubit.validate('');

      expect(cubit.state, const MobileNumberState(''));
      verifyZeroInteractions(phoneNumbers);
    });

    test('rejects an invalid number', () async {
      when(
        phoneNumbers.validate(
          any,
          acceptExtension: anyNamed('acceptExtension'),
        ),
      ).thenAnswer((_) async => const ValidationResult.invalid());
      final cubit = createCubit();

      await cubit.validate('+3161234');

      expect(cubit.state, const MobileNumberNotAccepted('+3161234'));
    });

    test('rejects a number that is not in its formatted form', () async {
      validatesAs(
        '0612345678',
        PhoneNumberType.mobile,
        flat: mobileNumber,
        pretty: '+31 6 12345678',
      );
      final cubit = createCubit();

      await cubit.validate('0612345678');

      expect(cubit.state, const MobileNumberNotAccepted('0612345678'));
    });

    test('does not accept extensions', () async {
      validatesAs(otherMobileNumber, PhoneNumberType.mobile);

      await createCubit().validate(otherMobileNumber);

      verify(
        phoneNumbers.validate(otherMobileNumber),
      ).called(1);
    });

    test('does not emit when closed while validating', () async {
      validatesAs(otherMobileNumber, PhoneNumberType.mobile);
      final cubit = MobileNumberCubit();

      final validation = cubit.validate(otherMobileNumber);
      await cubit.close();

      await expectLater(validation, completes);
    });
  });

  group('changeMobileNumber', () {
    test('changes the mobile number in the portal', () async {
      when(auth.changeMobileNumber(any)).thenAnswer((_) async => true);
      final cubit = createCubit();

      await cubit.changeMobileNumber(otherMobileNumber);

      expect(cubit.state, const MobileNumberAccepted(otherMobileNumber));
      verify(auth.changeMobileNumber(otherMobileNumber)).called(1);
      expect(
        GetLoggedInUserUseCase()().settings.get(CallSetting.mobileNumber),
        otherMobileNumber,
      );
    });

    test('is not accepted when the portal rejects it', () async {
      when(auth.changeMobileNumber(any)).thenAnswer((_) async => false);
      final cubit = createCubit();

      await cubit.changeMobileNumber(otherMobileNumber);

      expect(cubit.state, const MobileNumberNotAccepted(otherMobileNumber));
    });

    test('accepts an empty number without changing anything', () async {
      final cubit = createCubit();

      await cubit.changeMobileNumber('');

      expect(cubit.state, const MobileNumberAccepted(''));
      verifyNever(auth.changeMobileNumber(any));
    });

    test('accepts the current number without changing anything', () async {
      final cubit = createCubit();

      await cubit.changeMobileNumber(mobileNumber);

      expect(cubit.state, const MobileNumberAccepted(mobileNumber));
      verifyNever(auth.changeMobileNumber(any));
    });
  });
}
