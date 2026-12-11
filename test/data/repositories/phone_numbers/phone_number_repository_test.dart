import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../chopper_responses.dart';

void main() {
  late MockPhoneNumberService service;
  late PhoneNumberRepository repository;

  setUp(() {
    provideDummyResponses();
    service = MockPhoneNumberService();
    repository = PhoneNumberRepository(service);
  });

  Map<String, dynamic> validJson({String numberType = 'Mobile'}) => {
    'is_valid': true,
    'international_formatted': '+31 6 12345678',
    'dial_number': TestFactory.mobileNumber,
    'number_type': numberType,
    'country_calling_code': 31,
    'country': 'NL',
    'location': 'Netherlands',
  };

  void stubValidate(Map<String, dynamic> body) => when(
    service.validate(any, acceptExtension: anyNamed('acceptExtension')),
  ).thenAnswer((_) async => successResponse(body));

  test('maps a valid number', () async {
    stubValidate(validJson());

    final result = await repository.validate(TestFactory.mobileNumber);

    expect(
      result,
      const ValidationResult.valid(
        pretty: '+31 6 12345678',
        flat: TestFactory.mobileNumber,
        type: PhoneNumberType.mobile,
        callingCode: '31',
        countryCode: 'NL',
        location: 'Netherlands',
      ),
    );
  });

  test('does not accept extensions by default', () async {
    stubValidate(validJson());

    await repository.validate(TestFactory.mobileNumber);

    verify(service.validate(TestFactory.mobileNumber, acceptExtension: false));
  });

  test('passes on accepting extensions', () async {
    stubValidate(validJson());

    await repository.validate('0201234567-12', acceptExtension: true);

    verify(service.validate('0201234567-12'));
  });

  test('is invalid when the api says so', () async {
    stubValidate({'is_valid': false});

    expect(
      await repository.validate('123'),
      const ValidationResult.invalid(),
    );
  });

  for (final statusCode in [400, 500]) {
    test('is invalid for a $statusCode response', () async {
      when(
        service.validate(any, acceptExtension: anyNamed('acceptExtension')),
      ).thenAnswer((_) async => errorResponse(statusCode));

      expect(
        await repository.validate('123'),
        const ValidationResult.invalid(),
      );
    });
  }

  group('number type', () {
    final types = {
      'Mobile': PhoneNumberType.mobile,
      'Internal': PhoneNumberType.internal,
      'Fixed': PhoneNumberType.fixed,
      'Premium': PhoneNumberType.unknown,
      'mobile': PhoneNumberType.unknown,
    };

    for (final MapEntry(key: value, value: type) in types.entries) {
      test('maps "$value" to $type', () async {
        stubValidate(validJson(numberType: value));

        final result =
            await repository.validate(TestFactory.mobileNumber)
                as ValidPhoneNumberResult;

        expect(result.type, type);
      });
    }
  });
}
