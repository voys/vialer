import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/call_through/call_through_exception.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/call_through/call_through.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../chopper_responses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockVoipgridService service;
  late MockNormalizePhoneNumber normalizePhoneNumber;
  late CallThroughRepository repository;
  late User user;

  Future<void> setUpUser({
    String mobileNumber = TestFactory.mobileNumber,
    String outgoingNumber = '+31201234567',
    bool hasAppAccount = true,
  }) async {
    user = TestFactory.user(
      appAccount: hasAppAccount ? TestFactory.appAccount() : null,
    );
    await registerInMemoryStorage(
      user: user,
      values: {
        'call_setting_mobile_number': mobileNumber,
        'call_setting_outgoing_number': '"$outgoingNumber"',
      },
    );
  }

  void stubCallThrough(String regionNumber) => when(
    service.callthrough(destination: anyNamed('destination')),
  ).thenAnswer((_) async => successResponse({'phonenumber': regionNumber}));

  void stubNormalize(String? result) => when(
    normalizePhoneNumber(
      number: anyNamed('number'),
      isoCode: anyNamed('isoCode'),
    ),
  ).thenAnswer((_) async => result);

  setUp(() async {
    provideDummyResponses();
    service = MockVoipgridService();
    normalizePhoneNumber = MockNormalizePhoneNumber();
    repository = CallThroughRepository(service, normalizePhoneNumber);
    await setUpUser();
  });

  group('retrieveRegionNumber', () {
    test('returns the region number for a normalized destination', () async {
      stubNormalize('+31201234567');
      stubCallThrough('+31851234567');

      final regionNumber = await repository.retrieveRegionNumber(
        '+31201234567',
        user: user,
      );

      expect(regionNumber, '+31851234567');
      verify(service.callthrough(destination: '+31201234567'));
    });

    test('does not normalize internal numbers', () async {
      stubCallThrough('+31851234567');

      await repository.retrieveRegionNumber('201', user: user);

      verify(service.callthrough(destination: '201'));
      verifyZeroInteractions(normalizePhoneNumber);
    });

    test('throws for internal numbers without an app account', () async {
      await setUpUser(hasAppAccount: false);

      expect(
        repository.retrieveRegionNumber('201', user: user),
        throwsA(isA<InternalNumberWithoutAppAccountException>()),
      );
      verifyZeroInteractions(service);
    });

    test('allows external numbers without an app account', () async {
      await setUpUser(hasAppAccount: false);
      stubNormalize('+31201234567');
      stubCallThrough('+31851234567');

      final regionNumber = await repository.retrieveRegionNumber(
        '+31201234567',
        user: user,
      );

      expect(regionNumber, '+31851234567');
    });

    test('normalizes international numbers without an iso code', () async {
      stubNormalize('+4930123456');
      stubCallThrough('+31851234567');

      await repository.retrieveRegionNumber('+4930123456', user: user);

      verify(normalizePhoneNumber(number: '+4930123456', isoCode: null));
    });

    test('replaces a leading 00 with +', () async {
      stubNormalize('+4930123456');
      stubCallThrough('+31851234567');

      await repository.retrieveRegionNumber('004930123456', user: user);

      verify(normalizePhoneNumber(number: '+4930123456', isoCode: null));
    });

    test('uses the country of the outgoing number for local numbers', () async {
      await setUpUser(
        outgoingNumber: '+3230123456',
      );
      stubNormalize('+3221234567');
      stubCallThrough('+31851234567');

      await repository.retrieveRegionNumber('021234567', user: user);

      verify(normalizePhoneNumber(number: '021234567', isoCode: 'BE'));
    });

    test('falls back to the country of the mobile number', () async {
      await setUpUser(
        mobileNumber: '+27821234567',
        outgoingNumber: 'suppressed',
      );
      stubNormalize('+27211234567');
      stubCallThrough('+31851234567');

      await repository.retrieveRegionNumber('0211234567', user: user);

      verify(normalizePhoneNumber(number: '0211234567', isoCode: 'ZA'));
    });

    test('throws when no supported country can be found', () async {
      await setUpUser(
        mobileNumber: '+33612345678',
        outgoingNumber: 'suppressed',
      );

      expect(
        repository.retrieveRegionNumber('0201234567', user: user),
        throwsA(isA<IsoCodeNotFoundException>()),
      );
    });

    test('throws without a mobile number', () async {
      await setUpUser(mobileNumber: '');

      expect(
        repository.retrieveRegionNumber('0201234567', user: user),
        throwsA(isA<NoMobileNumberException>()),
      );
      verifyZeroInteractions(service);
    });

    test('throws when the number cannot be normalized', () async {
      stubNormalize(null);

      expect(
        repository.retrieveRegionNumber('0201234567', user: user),
        throwsA(isA<NormalizationException>()),
      );
    });

    test('throws when the number is too long', () async {
      when(
        normalizePhoneNumber(
          number: anyNamed('number'),
          isoCode: anyNamed('isoCode'),
        ),
      ).thenThrow(
        PlatformException(
          code: 'error',
          message: 'The string supplied is too long to be a phone number.',
        ),
      );

      expect(
        repository.retrieveRegionNumber('0201234567', user: user),
        throwsA(isA<NumberTooLongException>()),
      );
    });

    test('throws for other platform errors when normalizing', () async {
      when(
        normalizePhoneNumber(
          number: anyNamed('number'),
          isoCode: anyNamed('isoCode'),
        ),
      ).thenThrow(PlatformException(code: 'error', message: 'Other'));

      expect(
        repository.retrieveRegionNumber('0201234567', user: user),
        throwsA(isA<NormalizationException>()),
      );
    });

    group('maps api errors', () {
      final errors = {
        '{"destination": ["invalid_destination"]}':
            isA<InvalidDestinationException>(),
        '{"mobile_nr": ["no_mobile_number"]}': isA<NoMobileNumberException>(),
        '{"destination": ["unsupported_region"]}':
            isA<UnsupportedRegionException>(),
      };

      for (final MapEntry(key: error, value: matcher) in errors.entries) {
        test(error, () async {
          stubNormalize('+31201234567');
          when(
            service.callthrough(destination: anyNamed('destination')),
          ).thenAnswer((_) async => errorResponse(400, error: error));

          expect(
            repository.retrieveRegionNumber('+31201234567', user: user),
            throwsA(matcher),
          );
        });
      }

      test('to a generic exception when unknown', () async {
        stubNormalize('+31201234567');
        when(
          service.callthrough(destination: anyNamed('destination')),
        ).thenAnswer((_) async => errorResponse(500, error: 'Server error'));

        expect(
          repository.retrieveRegionNumber('+31201234567', user: user),
          throwsA(
            predicate((e) => e.runtimeType == CallThroughException),
          ),
        );
      });
    });
  });

  group('call', () {
    test('throws without a region number', () async {
      expect(
        repository.call('+31201234567', null, user: user),
        throwsA(isA<CallThroughException>()),
      );
    });

    test('dials the region number', () async {
      final launched = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/url_launcher'),
            (call) async {
              launched.add((call.arguments as Map)['url']);
              return true;
            },
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/url_launcher'),
              null,
            ),
      );

      await repository.call('+31201234567', '+31851234567', user: user);

      expect(launched, ['tel:+31851234567']);
    });
  });
}
