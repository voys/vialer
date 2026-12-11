import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/calling/call_through/normalize_phone_number.dart';

import '../../../../test_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.bottlepay/flutter_libphonenumber');
  late List<MethodCall> calls;

  /// Mimics the native library: [parse] answers the "parse" calls.
  void mockLibrary(Map<String, Object?> Function(MethodCall call) parse) {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'get_all_supported_regions' => {
              'NL': {'phoneCode': '31', 'countryName': 'Netherlands'},
              'BE': {'phoneCode': '32', 'countryName': 'Belgium'},
            },
            'parse' => parse(call),
            _ => null,
          };
        });
  }

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  Map<String, Object?> argumentsOf(String method) =>
      (calls.singleWhere((call) => call.method == method).arguments as Map)
          .cast<String, Object?>();

  group('without an ISO code', () {
    test('returns the E.164 format of the number', () async {
      mockLibrary((_) => {'e164': TestFactory.mobileNumber});

      final result = await NormalizePhoneNumber()(
        number: '+31 6 12345678',
        isoCode: null,
      );

      expect(result, TestFactory.mobileNumber);
      expect(argumentsOf('parse'), {'phone': '+31 6 12345678', 'region': null});
    });

    test('returns null when the library has no E.164 format', () async {
      mockLibrary((_) => {});

      expect(
        await NormalizePhoneNumber()(number: '+31', isoCode: null),
        isNull,
      );
    });

    test('passes on errors of the library', () async {
      mockLibrary(
        (_) => throw PlatformException(
          code: 'InvalidNumber',
          message: 'The string supplied is too long to be a phone number.',
        ),
      );

      await expectLater(
        NormalizePhoneNumber()(number: '+3161234567891234', isoCode: null),
        throwsA(isA<PlatformException>()),
      );
    });
  });

  group('with an ISO code', () {
    test('parses the number for that region', () async {
      mockLibrary((_) => {'e164': TestFactory.mobileNumber});

      final result = await NormalizePhoneNumber()(
        number: '0612345678',
        isoCode: 'NL',
      );

      expect(result, TestFactory.mobileNumber);
      expect(argumentsOf('parse'), {'phone': '0612345678', 'region': 'NL'});
    });

    test('accepts a lower case ISO code', () async {
      mockLibrary((_) => {'e164': '+3221234567'});

      final result = await NormalizePhoneNumber()(
        number: '021234567',
        isoCode: 'be',
      );

      expect(result, '+3221234567');
      expect(argumentsOf('parse')['region'], 'BE');
    });

    test('returns null for an unsupported region', () async {
      mockLibrary((_) => {'e164': TestFactory.mobileNumber});

      final result = await NormalizePhoneNumber()(
        number: '0612345678',
        isoCode: 'XX',
      );

      expect(result, isNull);
      expect(calls.where((call) => call.method == 'parse'), isEmpty);
    });

    test('returns null when the library cannot parse the number', () async {
      mockLibrary((_) => throw PlatformException(code: 'InvalidNumber'));

      expect(
        await NormalizePhoneNumber()(number: '06', isoCode: 'NL'),
        isNull,
      );
    });
  });
}
