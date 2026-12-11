import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

/// Mirrors how a user is persisted: encoded to a JSON string and back.
User _roundTrip(User user) => User.fromJson(
  jsonDecode(jsonEncode(user.toJson())) as Map<String, dynamic>,
);

void main() {
  group('fullName', () {
    test('joins first name, preposition and last name', () {
      final user = TestFactory.user(
        firstName: 'Jan',
        preposition: 'van der',
        lastName: 'Berg',
      );

      expect(user.fullName, 'Jan van der Berg');
    });

    test('leaves out an empty preposition', () {
      final user = TestFactory.user(firstName: 'Jan', lastName: 'Berg');

      expect(user.fullName, 'Jan Berg');
    });

    test('leaves out blank parts', () {
      final user = TestFactory.user(
        firstName: ' ',
        preposition: '  ',
        lastName: 'Berg',
      );

      expect(user.fullName, 'Berg');
    });

    test('is empty when every part is blank', () {
      final user = TestFactory.user(firstName: '', lastName: '');

      expect(user.fullName, isEmpty);
    });
  });

  group('isAllowedVoipCalling', () {
    test('is true with an app account that has a sip user id', () {
      final user = TestFactory.user(appAccount: TestFactory.appAccount());

      expect(user.isAllowedVoipCalling, isTrue);
    });

    test('is false without an app account', () {
      expect(TestFactory.user().isAllowedVoipCalling, isFalse);
    });

    test('is false when the sip user id is blank', () {
      final user = TestFactory.user(
        appAccount: TestFactory.appAccount(sipUserId: ' '),
      );

      expect(user.isAllowedVoipCalling, isFalse);
    });
  });

  group('appAccountId', () {
    test('is the last path segment of the app account url', () {
      final user = TestFactory.user(
        appAccountUrl: Uri.parse('https://example.com/api/phoneaccount/1234'),
      );

      expect(user.appAccountId, '1234');
      expect(user.hasAppAccount, isTrue);
    });

    test('ignores a trailing slash', () {
      final user = TestFactory.user(
        appAccountUrl: Uri.parse('https://example.com/api/phoneaccount/1234/'),
      );

      expect(user.appAccountId, '1234');
    });

    test('is null without an app account url', () {
      final user = TestFactory.user();

      expect(user.appAccountId, isNull);
      expect(user.hasAppAccount, isFalse);
    });

    test('is null when the url has no path', () {
      final user = TestFactory.user(
        appAccountUrl: Uri.parse('https://example.com/'),
      );

      expect(user.appAccountId, isNull);
      expect(user.hasAppAccount, isFalse);
    });
  });

  group('hasPermission', () {
    test('is true for a granted permission', () {
      final user = TestFactory.user(
        permissions: {Permission.canSeeClientCalls},
      );

      expect(user.hasPermission(Permission.canSeeClientCalls), isTrue);
    });

    test('is false for a permission that was not granted', () {
      final user = TestFactory.user(
        permissions: {Permission.canSeeClientCalls},
      );

      expect(user.hasPermission(Permission.canViewVoicemailAccounts), isFalse);
    });
  });

  group('hasSummarizeCallTranscriptionsModule', () {
    test('is true when the client has the module enabled', () {
      final user = TestFactory.user(
        client: TestFactory.client(
          enabledModules: [Module.summarizeCallTranscriptions],
        ),
      );

      expect(user.hasSummarizeCallTranscriptionsModule, isTrue);
    });

    test('is false when only other modules are enabled', () {
      final user = TestFactory.user(
        client: TestFactory.client(
          enabledModules: [
            Module.callRecording,
            Module.transcribeCallRecordings,
          ],
        ),
      );

      expect(user.hasSummarizeCallTranscriptionsModule, isFalse);
    });
  });

  test('settings is the registered SettingsRepository', () async {
    await registerInMemoryStorage();

    expect(TestFactory.user().settings, isA<SettingsRepository>());
  });

  group('copyWith', () {
    test('keeps every value when nothing is passed', () {
      final user = TestFactory.user(
        appAccount: TestFactory.appAccount(),
        webphoneAccountId: '42',
        appAccountUrl: TestFactory.url(),
      );

      expect(user.copyWith(), user);
    });

    test('clears the app account when the callback returns null', () {
      final user = TestFactory.user(appAccount: TestFactory.appAccount());

      expect(user.copyWith(appAccount: () => null).appAccount, isNull);
    });

    test('replaces the app account', () {
      final appAccount = TestFactory.appAccount();
      final user = TestFactory.user(appAccount: TestFactory.appAccount());

      expect(
        user.copyWith(appAccount: () => appAccount).appAccount,
        appAccount,
      );
    });

    test('clears the webphone account id when the callback returns null', () {
      final user = TestFactory.user(webphoneAccountId: '42');

      expect(
        user.copyWith(webphoneAccountId: () => null).webphoneAccountId,
        isNull,
      );
    });

    test('replaces simple values', () {
      final client = TestFactory.client();
      final user = TestFactory.user().copyWith(
        uuid: 'uuid',
        email: 'jan@example.com',
        firstName: 'Jan',
        preposition: 'de',
        lastName: 'Vries',
        token: 'token',
        client: client,
        permissions: {Permission.canSeeClientCalls},
      );

      expect(user.uuid, 'uuid');
      expect(user.email, 'jan@example.com');
      expect(user.fullName, 'Jan de Vries');
      expect(user.token, 'token');
      expect(user.client, client);
      expect(user.permissions, {Permission.canSeeClientCalls});
    });
  });

  group('copyFrom', () {
    test('takes every value from the other user', () {
      final other = TestFactory.user(
        appAccount: TestFactory.appAccount(),
        appAccountUrl: TestFactory.url(),
        webphoneAccountId: '42',
        permissions: {Permission.canSeeClientCalls},
      );

      expect(TestFactory.user().copyFrom(other), other);
    });

    test('clears the app account and webphone account the other lacks', () {
      final user = TestFactory.user(
        appAccount: TestFactory.appAccount(),
        webphoneAccountId: '42',
      );

      final copy = user.copyFrom(TestFactory.user());

      expect(copy.appAccount, isNull);
      expect(copy.webphoneAccountId, isNull);
    });
  });

  group('JSON', () {
    test('round trips a fully populated user', () {
      final user = TestFactory.user(
        preposition: 'van',
        appAccountUrl: TestFactory.url(),
        webphoneAccountId: '42',
        appAccount: TestFactory.appAccount(),
        permissions: {
          Permission.canSeeClientCalls,
          Permission.canViewVoicemailAccounts,
        },
        client: TestFactory.client(
          outgoingNumbers: [TestFactory.outgoingNumber()],
          enabledModules: [Module.callRecording],
        ),
      );

      final roundTripped = _roundTrip(user);

      expect(roundTripped.uuid, user.uuid);
      expect(roundTripped.fullName, user.fullName);
      expect(roundTripped.token, user.token);
      expect(roundTripped.appAccountUrl, user.appAccountUrl);
      expect(roundTripped.webphoneAccountId, user.webphoneAccountId);
      expect(roundTripped.appAccount, user.appAccount);
      expect(roundTripped.permissions, user.permissions);
      expect(
        roundTripped.client.outgoingNumbers.toList(),
        user.client.outgoingNumbers.toList(),
      );
      expect(roundTripped.client.enabledModules, user.client.enabledModules);
    });

    test('stores the app account under the voip key', () {
      final user = TestFactory.user(appAccount: TestFactory.appAccount());

      expect(user.toJson()['voip'], user.appAccount!.toJson());
    });

    test('reads a missing preposition and permissions as empty', () {
      final json = _roundTrip(TestFactory.user()).toJson()
        ..remove('preposition')
        ..remove('permissions');

      final user = User.fromJson(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
      );

      expect(user.preposition, isEmpty);
      expect(user.permissions, isEmpty);
    });

    test('reads an app account without a password as no app account', () {
      final json =
          jsonDecode(
                jsonEncode(
                  TestFactory.user(appAccount: TestFactory.appAccount()),
                ),
              )
              as Map<String, dynamic>;
      (json['voip'] as Map<String, dynamic>)['appaccount_password'] = null;

      expect(User.fromJson(json).appAccount, isNull);
    });

    test('a round-tripped user is == to the original', () {
      final user = TestFactory.user(appAccount: TestFactory.appAccount());

      expect(_roundTrip(user) == user, isTrue);
    });
  });
}
