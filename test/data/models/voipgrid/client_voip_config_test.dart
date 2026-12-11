import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';

import '../../../test_factory.dart';

void main() {
  group('fromJson', () {
    test('prefixes a middleware host with https', () {
      final config = ClientVoipConfig.fromJson({
        'MIDDLEWARE': 'middleware.example.com',
        'SIP_TLS': 'sip.example.com',
      });

      expect(config.middlewareUrl, Uri.parse('https://middleware.example.com'));
    });

    test('keeps a middleware url that already has https', () {
      final config = ClientVoipConfig.fromJson({
        'MIDDLEWARE': 'https://middleware.example.com',
        'SIP_TLS': 'sip.example.com',
      });

      expect(config.middlewareUrl, Uri.parse('https://middleware.example.com'));
    });

    test('keeps the sip url as given', () {
      final config = ClientVoipConfig.fromJson({
        'MIDDLEWARE': 'middleware.example.com',
        'SIP_TLS': 'sip.example.com:5061',
      });

      expect(config.sipUrl.toString(), 'sip.example.com:5061');
    });
  });

  test('round trips through JSON', () {
    final config = TestFactory.clientVoipConfig();

    expect(
      ClientVoipConfig.fromJson(ClientVoipConfig.serializeToJson(config)),
      config,
    );
  });

  group('isFallback', () {
    test('is true for the fallback config', () {
      expect(ClientVoipConfig.fallback().isFallback, isTrue);
    });

    test('is false for a client specific config', () {
      expect(TestFactory.clientVoipConfig().isFallback, isFalse);
    });
  });
}
