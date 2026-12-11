import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/domain/usecases/phone_numbers/validate_mobile_phone_number.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockPhoneNumberRepository phoneNumbers;

  setUp(() {
    provideDummy<ValidationResult>(const ValidationResult.invalid());
    phoneNumbers = MockPhoneNumberRepository();
    registerMock<PhoneNumberRepository>(phoneNumbers);
  });

  void givenType(PhoneNumberType type) => when(
    phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
  ).thenAnswer((_) async => TestFactory.validPhoneNumberResult(type: type));

  test('accepts a mobile number in any format', () async {
    givenType(PhoneNumberType.mobile);

    expect(await ValidateMobilePhoneNumber()('06 1234 5678'), isTrue);
    verify(
      phoneNumbers.validate('06 1234 5678', acceptExtension: true),
    ).called(1);
  });

  for (final type in [
    PhoneNumberType.fixed,
    PhoneNumberType.internal,
    PhoneNumberType.unknown,
  ]) {
    test('rejects a ${type.name} number', () async {
      givenType(type);

      expect(await ValidateMobilePhoneNumber()('0201234567'), isFalse);
    });
  }

  test('rejects an invalid number', () async {
    when(
      phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
    ).thenAnswer((_) async => const ValidationResult.invalid());

    expect(await ValidateMobilePhoneNumber()('06'), isFalse);
  });
}
