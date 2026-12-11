import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/country.dart';
import 'package:vialer/data/repositories/onboarding/country_repository.dart';
import 'package:vialer/domain/usecases/onboarding/get_countries.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('returns the countries', () async {
    final repository = MockCountryRepository();
    registerMock<CountryRepository>(repository);
    const countries = [
      Country(name: 'Netherlands', isoCode: 'NL', callingCode: '31'),
    ];
    when(repository.getCountries()).thenAnswer((_) async => countries);

    expect(await GetCountriesUseCase()(), countries);
  });
}
