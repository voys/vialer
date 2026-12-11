import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/domain/usecases/phone_numbers/strictly_validate_mobile_phone_number.dart';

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

  void givenValid({PhoneNumberType type = PhoneNumberType.mobile}) =>
      when(
        phoneNumbers.validate(
          any,
          acceptExtension: anyNamed('acceptExtension'),
        ),
      ).thenAnswer(
        (_) async => TestFactory.validPhoneNumberResult(
          pretty: '+31 6 12345678',
          flat: TestFactory.mobileNumber,
          type: type,
        ),
      );

  test('accepts a mobile number in the international format', () async {
    givenValid();

    expect(
      await StrictlyValidateMobilePhoneNumber()(TestFactory.mobileNumber),
      isTrue,
    );
    verify(phoneNumbers.validate(TestFactory.mobileNumber)).called(1);
  });

  test('rejects a mobile number in a national format', () async {
    givenValid();

    expect(await StrictlyValidateMobilePhoneNumber()('0612345678'), isFalse);
  });
}
