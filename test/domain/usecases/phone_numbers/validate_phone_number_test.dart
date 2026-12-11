import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/domain/usecases/phone_numbers/validate_phone_number.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  const pretty = '+31 6 12345678';
  const flat = TestFactory.mobileNumber;

  late MockPhoneNumberRepository phoneNumbers;

  setUp(() {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    phoneNumbers = MockPhoneNumberRepository();
    registerMock<PhoneNumberRepository>(phoneNumbers);
  });

  void givenResult(ValidationResult result) => when(
    phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
  ).thenAnswer((_) async => result);

  void givenValid({PhoneNumberType type = PhoneNumberType.mobile}) =>
      givenResult(
        TestFactory.validPhoneNumberResult(
          pretty: pretty,
          flat: flat,
          type: type,
        ),
      );

  test('rejects an invalid number', () async {
    givenResult(const ValidationResult.invalid());

    expect(await ValidatePhoneNumber()('0612'), isFalse);
  });

  test('accepts a valid number of any type', () async {
    givenValid(type: PhoneNumberType.fixed);

    expect(await ValidatePhoneNumber()('020 123 4567'), isTrue);
  });

  test('accepts extensions unless strict', () async {
    givenValid();

    await ValidatePhoneNumber()(flat);
    verify(phoneNumbers.validate(flat, acceptExtension: true)).called(1);

    await ValidatePhoneNumber()(flat, strict: true);
    verify(phoneNumbers.validate(flat)).called(1);
  });

  group('with valid types', () {
    test('accepts a number of one of the types', () async {
      givenValid(type: PhoneNumberType.fixed);

      expect(
        await ValidatePhoneNumber()(
          '0201234567',
          validTypes: [PhoneNumberType.mobile, PhoneNumberType.fixed],
        ),
        isTrue,
      );
    });

    test('rejects a number of another type', () async {
      givenValid(type: PhoneNumberType.fixed);

      expect(
        await ValidatePhoneNumber()(
          '0201234567',
          validTypes: [PhoneNumberType.mobile],
        ),
        isFalse,
      );
    });

    test('rejects a number of unknown type', () async {
      givenValid(type: PhoneNumberType.unknown);

      expect(
        await ValidatePhoneNumber()(
          '0201234567',
          validTypes: [PhoneNumberType.mobile],
        ),
        isFalse,
      );
    });
  });

  group('strictly', () {
    const mobileOnly = [PhoneNumberType.mobile];

    test('accepts a number entered in the flat format', () async {
      givenValid();

      expect(
        await ValidatePhoneNumber()(flat, validTypes: mobileOnly, strict: true),
        isTrue,
      );
    });

    test('accepts a number entered in the pretty format', () async {
      givenValid();

      expect(
        await ValidatePhoneNumber()(
          pretty,
          validTypes: mobileOnly,
          strict: true,
        ),
        isTrue,
      );
    });

    test('rejects a number in a format that must be reformatted', () async {
      givenValid();

      expect(
        await ValidatePhoneNumber()(
          '0612345678',
          validTypes: mobileOnly,
          strict: true,
        ),
        isFalse,
      );
    });

    test('rejects an invalid number', () async {
      givenResult(const ValidationResult.invalid());

      expect(
        await ValidatePhoneNumber()(flat, validTypes: mobileOnly, strict: true),
        isFalse,
      );
    });
  });
}
