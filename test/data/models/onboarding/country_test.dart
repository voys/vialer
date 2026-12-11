import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/onboarding/country.dart';

Country _country(String isoCode) =>
    Country(name: 'Country', isoCode: isoCode, callingCode: '31');

void main() {
  test('flag is the emoji for the iso code', () {
    expect(_country('NL').flag, '🇳🇱');
    expect(_country('DE').flag, '🇩🇪');
  });

  test('flag accepts a lower case iso code', () {
    expect(_country('be').flag, '🇧🇪');
  });

  test('flag is empty without an iso code', () {
    expect(_country('').flag, isEmpty);
  });
}
