import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/domain/usecases/phone_numbers/describe_phone_number.dart';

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

  test('describes a valid number', () async {
    final result = TestFactory.validPhoneNumberResult();
    when(
      phoneNumbers.validate(TestFactory.mobileNumber),
    ).thenAnswer((_) async => result);

    expect(await DescribePhoneNumber()(TestFactory.mobileNumber), result);
  });

  test('describes an invalid number without accepting extensions', () async {
    when(
      phoneNumbers.validate(any, acceptExtension: anyNamed('acceptExtension')),
    ).thenAnswer((_) async => const ValidationResult.invalid());

    expect(
      await DescribePhoneNumber()('123'),
      isA<InvalidPhoneNumberResult>(),
    );
    verify(phoneNumbers.validate('123')).called(1);
  });
}
