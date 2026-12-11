import 'package:flutter/services.dart';
import 'package:flutter_libphonenumber/flutter_libphonenumber.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/country.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/onboarding/country_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/controllers/mobile_number/country_field/cubit.dart';

import '../../../../../../mocks.dart';
import '../../../../../../test_factory.dart';
import '../../../../../../utils/dependency_locator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const belgium = Country(name: 'Belgium', isoCode: 'BE', callingCode: '32');
  const germany = Country(name: 'Germany', isoCode: 'DE', callingCode: '49');
  const netherlands = Country(
    name: 'Netherlands',
    isoCode: 'NL',
    callingCode: '31',
  );
  const southAfrica = Country(
    name: 'South Africa',
    isoCode: 'ZA',
    callingCode: '27',
  );
  const unitedKingdom = Country(
    name: 'United Kingdom',
    isoCode: 'GB',
    callingCode: '44',
  );
  const unitedStates = Country(
    name: 'United States',
    isoCode: 'US',
    callingCode: '1',
  );
  const countries = [
    belgium,
    germany,
    netherlands,
    southAfrica,
    unitedKingdom,
    unitedStates,
  ];

  late MockCountryRepository countryRepository;
  late String deviceCountryCode;

  setUpAll(() async {
    // The phone number formatting needs the country metadata the plugin
    // normally loads from the platform.
    await CountryManager().loadCountries(
      phoneCodesMap: {
        'GB': const CountryWithPhoneCode.gb(),
        'US': const CountryWithPhoneCode.us(),
        'NL': CountryWithPhoneCode(
          phoneCode: '31',
          countryCode: 'NL',
          exampleNumberMobileNational: '06 12345678',
          exampleNumberFixedLineNational: '010 123 4567',
          phoneMaskMobileNational: '00 00000000',
          phoneMaskFixedLineNational: '000 000 0000',
          exampleNumberMobileInternational: '+31 6 12345678',
          exampleNumberFixedLineInternational: '+31 10 123 4567',
          phoneMaskMobileInternational: '+00 0 00000000',
          phoneMaskFixedLineInternational: '+00 00 000 0000',
          countryName: 'Netherlands',
        ),
      },
    );
  });

  setUp(() async {
    deviceCountryCode = 'DE';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('country_codes'),
          (call) async => ['en', deviceCountryCode, <String, String>{}],
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('country_codes'), null),
    );

    await registerInMemoryStorage(user: TestFactory.user());
    await setMobileNumber(TestFactory.mobileNumber);
    countryRepository = MockCountryRepository();
    registerMock<CountryRepository>(countryRepository);
    when(countryRepository.getCountries()).thenAnswer((_) async => countries);
  });

  Future<CountriesCubit> createCubit() async {
    final cubit = CountriesCubit();
    addTearDown(cubit.close);
    await pumpEventQueue();
    return cubit;
  }

  test('starts out loading', () {
    final cubit = CountriesCubit();
    addTearDown(cubit.close);

    expect(cubit.state, const LoadingCountries());
  });

  test('lists the main countries first, followed by all countries', () async {
    final cubit = await createCubit();

    expect(
      (cubit.state as CountriesLoaded).countries,
      [belgium, germany, netherlands, southAfrica, ...countries],
    );
  });

  group('chooseCountryBasedOnUser', () {
    test('chooses the country of the mobile number of the user', () async {
      final cubit = await createCubit();

      expect(await cubit.chooseCountryBasedOnUser(), netherlands);
    });

    test('waits for the countries to be loaded', () async {
      final cubit = CountriesCubit();
      addTearDown(cubit.close);

      expect(await cubit.chooseCountryBasedOnUser(), netherlands);
    });

    test('chooses the country of the device without a mobile number', () async {
      await setMobileNumber('');
      final cubit = await createCubit();

      expect(await cubit.chooseCountryBasedOnUser(), germany);
    });

    test(
      'chooses the first country when the device country is not listed',
      () async {
        await setMobileNumber('');
        deviceCountryCode = 'FR';
        final cubit = await createCubit();

        expect(await cubit.chooseCountryBasedOnUser(), belgium);
      },
    );

    test('chooses the country of the given number', () async {
      final cubit = await createCubit();

      expect(
        await cubit.chooseCountryBasedOnUser('+447400123456'),
        unitedKingdom,
      );
      expect(
        await cubit.chooseCountryBasedOnUser('+12015550123'),
        unitedStates,
      );
    });

    test('chooses nothing for an internal number', () async {
      final cubit = await createCubit();

      expect(await cubit.chooseCountryBasedOnUser('233'), isNull);
    });

    test(
      'falls back to the mobile number for a number without calling code',
      () async {
        final cubit = await createCubit();

        expect(await cubit.chooseCountryBasedOnUser('0612345678'), netherlands);
      },
    );

    test('falls back to the device country for an unknown code', () async {
      final cubit = await createCubit();

      expect(await cubit.chooseCountryBasedOnUser('+999123456789'), germany);
    });
  });

  test('has no preferred country while loading', () async {
    final cubit = CountriesCubit();
    addTearDown(cubit.close);

    expect(await cubit.preferredCountry, isNull);
  });

  test('prefers the device country once loaded', () async {
    final cubit = await createCubit();

    expect(await cubit.preferredCountry, germany);
  });

  test('the flag is the emoji of the country code', () {
    expect(netherlands.flag, '🇳🇱');
  });
}

Future<void> setMobileNumber(String number) =>
    dependencyLocator<SettingsRepository>().change(
      CallSetting.mobileNumber,
      number,
    );
