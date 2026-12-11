import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/voipgrid/app_account.dart';

import '../../../test_factory.dart';

Map<String, dynamic> _json({
  Object? sipUserId = '123456789',
  Object? password = 'secret',
}) => {
  'appaccount_account_id': sipUserId,
  'appaccount_password': password,
  'appaccount_use_encryption': true,
  'appaccount_use_opus': false,
};

void main() {
  group('fromJson', () {
    test('reads the voipgrid keys', () {
      expect(
        AppAccount.fromJson(_json()),
        const AppAccount(
          sipUserId: '123456789',
          password: 'secret',
          useEncryption: true,
          useOpus: false,
        ),
      );
    });

    test('reads a numeric sip user id as a string', () {
      expect(AppAccount.fromJson(_json(sipUserId: 123)).sipUserId, '123');
    });

    test('reads a missing sip user id as empty', () {
      expect(AppAccount.fromJson(_json(sipUserId: null)).sipUserId, isEmpty);
    });
  });

  group('serializeFromJson', () {
    test('is null without json', () {
      expect(AppAccount.serializeFromJson(null), isNull);
    });

    test('is null without a password', () {
      expect(AppAccount.serializeFromJson(_json(password: null)), isNull);
    });

    test('reads a complete app account', () {
      expect(
        AppAccount.serializeFromJson(_json()),
        AppAccount.fromJson(_json()),
      );
    });
  });

  group('serializeToJson', () {
    test('is null without an app account', () {
      expect(AppAccount.serializeToJson(null), isNull);
    });

    test('round trips through a JSON string', () {
      final appAccount = TestFactory.appAccount(useOpus: false);
      final encoded = jsonEncode(AppAccount.serializeToJson(appAccount));

      expect(
        AppAccount.serializeFromJson(
          jsonDecode(encoded) as Map<String, dynamic>,
        ),
        appAccount,
      );
    });
  });

  group('NullableAppAccount', () {
    test('falls back to empty and false values without an app account', () {
      const AppAccount? appAccount = null;

      expect(appAccount.sipUserId, isEmpty);
      expect(appAccount.password, isEmpty);
      expect(appAccount.useEncryption, isFalse);
      expect(appAccount.useOpus, isFalse);
    });

    test('exposes the values of an app account', () {
      final appAccount = TestFactory.appAccount(
        sipUserId: '1',
        password: 'p',
        useEncryption: false,
      );

      expect(NullableAppAccount(appAccount).sipUserId, '1');
      expect(NullableAppAccount(appAccount).password, 'p');
      expect(NullableAppAccount(appAccount).useEncryption, isFalse);
      expect(NullableAppAccount(appAccount).useOpus, isTrue);
    });
  });
}
