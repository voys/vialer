import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/colltacts/colltact_tab.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/secure_storage/secure_storage_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';

void main() {
  late SharedPreferences preferences;
  late StorageRepository storage;

  Future<void> createStorage([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    preferences = await SharedPreferences.getInstance();
    storage = StorageRepository(
      preferences,
      SecureStorageRepository(MockSharedSecureStorage()),
    );
  }

  setUp(createStorage);

  group('user', () {
    test('is null when nothing is stored', () {
      expect(storage.user, isNull);
    });

    test('round trips a user with all optional fields', () {
      final user = TestFactory.user(
        preposition: 'van',
        appAccountUrl: Uri.parse('https://example.com/api/appaccount/123/'),
        webphoneAccountId: '456',
        appAccount: TestFactory.appAccount(),
        permissions: {Permission.canSeeClientCalls, Permission.canViewStats},
      );

      storage.user = user;

      final stored = storage.user!;
      expect(stored.uuid, user.uuid);
      expect(stored.email, user.email);
      expect(stored.preposition, 'van');
      expect(stored.token, user.token);
      expect(stored.appAccountUrl, user.appAccountUrl);
      expect(stored.webphoneAccountId, '456');
      expect(stored.appAccount, user.appAccount);
      expect(stored.client.uuid, user.client.uuid);
      expect(stored.permissions, user.permissions);
    });

    test('is stored under the system_user key', () {
      storage.user = TestFactory.user();

      expect(preferences.getString('system_user'), isNotNull);
    });

    test(
      'removes the stored user when set to null',
      () {
        storage
          ..user = TestFactory.user()
          ..user = null;

        expect(preferences.containsKey('system_user'), isFalse);
        expect(storage.user, isNull);
      },
    );

    group('migrates the old permissions format', () {
      Future<void> storeLegacyUser(Map<String, bool> permissions) async {
        final json =
            jsonDecode(jsonEncode(TestFactory.user())) as Map<String, dynamic>;
        json['permissions'] = permissions;
        await createStorage({'system_user': jsonEncode(json)});
      }

      test('converts every granted permission', () async {
        await storeLegacyUser({
          'canSeeClientCalls': true,
          'canChangeMobileNumberFallback': true,
          'canViewVoicemailAccounts': true,
          'canChangeOutgoingNumber': true,
          'canViewColleagues': true,
          'canViewVoipAccounts': true,
          'canViewDialPlans': true,
          'canViewStats': true,
          'canChangeOpeningHours': true,
        });

        expect(storage.user!.permissions, {
          Permission.canSeeClientCalls,
          Permission.canChangeMobileNumberFallback,
          Permission.canViewVoicemailAccounts,
          Permission.canChangeOutgoingNumber,
          Permission.canViewColleagues,
          Permission.canViewVoipAccounts,
          Permission.canViewDialPlans,
          Permission.canViewStats,
          Permission.canChangeOpeningHours,
        });
      });

      test('ignores permissions that are false', () async {
        await storeLegacyUser({
          'canSeeClientCalls': false,
          'canViewStats': true,
        });

        expect(storage.user!.permissions, {Permission.canViewStats});
      });

      test('results in no permissions for an empty map', () async {
        await storeLegacyUser({});

        expect(storage.user!.permissions, isEmpty);
      });
    });
  });

  group('logs', () {
    test('round trips and removes', () {
      storage.logs = 'a log';
      expect(storage.logs, 'a log');

      storage.logs = null;
      expect(storage.logs, isNull);
      expect(preferences.containsKey('logs'), isFalse);
    });

    test('appendLogs adds a line to existing logs', () async {
      storage.logs = 'first';

      await storage.appendLogs('second');

      expect(storage.logs, 'first\nsecond');
    });
  });

  group('string values', () {
    final keys = {
      'last_dialed_number': (
        (StorageRepository s) => s.lastDialedNumber,
        (StorageRepository s, String? v) => s.lastDialedNumber = v,
      ),
      'push_token': (
        (StorageRepository s) => s.pushToken,
        (StorageRepository s, String? v) => s.pushToken = v,
      ),
      'remote_notification_token': (
        (StorageRepository s) => s.remoteNotificationToken,
        (StorageRepository s, String? v) => s.remoteNotificationToken = v,
      ),
      'last_installed_version': (
        (StorageRepository s) => s.lastInstalledVersion,
        (StorageRepository s, String? v) => s.lastInstalledVersion = v,
      ),
    };

    for (final MapEntry(key: key, value: (get, set)) in keys.entries) {
      test('$key round trips and is removed when set to null', () {
        expect(get(storage), isNull);

        set(storage, 'value');
        expect(get(storage), 'value');
        expect(preferences.getString(key), 'value');

        set(storage, null);
        expect(get(storage), isNull);
        expect(preferences.containsKey(key), isFalse);
      });
    }
  });

  group('int values', () {
    final keys = {
      'call_through_calls_count': (
        (StorageRepository s) => s.callThroughCallsCount,
        (StorageRepository s, int? v) => s.callThroughCallsCount = v,
      ),
      'app_rating_survey_action_count': (
        (StorageRepository s) => s.appRatingSurveyActionCount,
        (StorageRepository s, int? v) => s.appRatingSurveyActionCount = v,
      ),
    };

    for (final MapEntry(key: key, value: (get, set)) in keys.entries) {
      test('$key round trips and is removed when set to null', () {
        expect(get(storage), isNull);

        set(storage, 0);
        expect(get(storage), 0);

        set(storage, 42);
        expect(preferences.getInt(key), 42);

        set(storage, null);
        expect(get(storage), isNull);
        expect(preferences.containsKey(key), isFalse);
      });
    }
  });

  group('date values', () {
    final keys = {
      'last_call_rating_asked_time': (
        (StorageRepository s) => s.lastCallRatingAskedTime,
        (StorageRepository s, DateTime? v) => s.lastCallRatingAskedTime = v,
      ),
      'app_rating_survey_shown_time': (
        (StorageRepository s) => s.appRatingSurveyShownTime,
        (StorageRepository s, DateTime? v) => s.appRatingSurveyShownTime = v,
      ),
      'last_periodic_identify_time': (
        (StorageRepository s) => s.lastPeriodicIdentifyTime,
        (StorageRepository s, DateTime? v) => s.lastPeriodicIdentifyTime = v,
      ),
    };

    for (final MapEntry(key: key, value: (get, set)) in keys.entries) {
      test('$key round trips as the same moment in UTC', () {
        final date = DateTime(2026, 3, 29, 2, 30, 15, 123);

        set(storage, date);

        final stored = get(storage)!;
        expect(stored.isUtc, isTrue);
        expect(stored.isAtSameMomentAs(date), isTrue);
        expect(preferences.getString(key), date.toUtc().toIso8601String());
      });

      test('$key is removed when set to null', () {
        set(storage, DateTime.now());
        set(storage, null);

        expect(get(storage), isNull);
        expect(preferences.containsKey(key), isFalse);
      });
    }
  });

  group('isLoggedInSomewhereElse', () {
    test('round trips and is removed when set to null', () {
      expect(storage.isLoggedInSomewhereElse, isNull);

      storage.isLoggedInSomewhereElse = false;
      expect(storage.isLoggedInSomewhereElse, isFalse);

      storage.isLoggedInSomewhereElse = true;
      expect(storage.isLoggedInSomewhereElse, isTrue);

      storage.isLoggedInSomewhereElse = null;
      expect(storage.isLoggedInSomewhereElse, isNull);
      expect(preferences.containsKey('is_logged_in_somewhere_else'), isFalse);
    });
  });

  group('non-nullable bool values', () {
    test('hasCompletedOnboarding defaults to false', () {
      expect(storage.hasCompletedOnboardingOrNull, isNull);
      expect(storage.hasCompletedOnboarding, isFalse);

      storage.hasCompletedOnboarding = true;

      expect(storage.hasCompletedOnboardingOrNull, isTrue);
      expect(storage.hasCompletedOnboarding, isTrue);
    });

    test('doNotShowOutgoingNumberSelector defaults to false', () {
      expect(storage.doNotShowOutgoingNumberSelectorOrNull, isNull);
      expect(storage.doNotShowOutgoingNumberSelector, isFalse);

      storage.doNotShowOutgoingNumberSelector = true;

      expect(storage.doNotShowOutgoingNumberSelectorOrNull, isTrue);
      expect(storage.doNotShowOutgoingNumberSelector, isTrue);
    });

    test('isUsingScreenReader defaults to false', () {
      expect(storage.isUsingScreenReader, isFalse);

      storage.isUsingScreenReader = true;
      expect(storage.isUsingScreenReader, isTrue);

      storage.isUsingScreenReader = false;
      expect(storage.isUsingScreenReader, isFalse);
    });
  });

  group('previousSessionSettings', () {
    test('is empty when nothing is stored', () {
      expect(storage.previousSessionSettings, isEmpty);
    });
  });

  group('colleagues', () {
    test('is empty when nothing is stored', () {
      expect(storage.colleagues, isEmpty);
    });

    test('round trips connected colleagues and voip accounts', () {
      final colleagues = [
        TestFactory.colleague(
          context: const [ColleagueContext.inCall()],
          status: ColleagueAvailabilityStatus.busy,
        ),
        TestFactory.colleague(status: null),
        TestFactory.unconnectedVoipAccount(),
      ];

      storage.colleagues = colleagues;

      expect(storage.colleagues, colleagues);
    });

    test('is empty when the stored value is blank', () async {
      await createStorage({'colleagues': '  '});

      expect(storage.colleagues, isEmpty);
    });

    test('is empty when the stored value is not valid json', () async {
      await createStorage({'colleagues': '[{'});

      expect(storage.colleagues, isEmpty);
    });
  });

  group('sharedContacts', () {
    test('is empty when nothing is stored', () {
      expect(storage.sharedContacts, isEmpty);
    });

    test('round trips shared contacts', () {
      final contacts = [
        TestFactory.sharedContact(companyName: 'Voys'),
        TestFactory.sharedContact(phoneNumbers: []),
      ];

      storage.sharedContacts = contacts;

      expect(storage.sharedContacts, contacts);
      expect(preferences.containsKey('sharedContacts'), isTrue);
    });

    test('is empty when the stored value is not valid json', () async {
      await createStorage({'sharedContacts': 'nope'});

      expect(storage.sharedContacts, isEmpty);
    });
  });

  group('grantedVoipgridPermissions', () {
    test('is empty when nothing is stored', () {
      expect(storage.grantedVoipgridPermissions, isEmpty);
    });

    test('round trips sorted permissions', () {
      storage.grantedVoipgridPermissions = ['b.permission', 'a.permission'];

      expect(storage.grantedVoipgridPermissions, [
        'a.permission',
        'b.permission',
      ]);
    });

    test('drops nulls and stringifies other values when reading', () async {
      await createStorage({
        'granted_voipgrid_permissions': '["b", null, 1]',
      });

      expect(storage.grantedVoipgridPermissions, ['1', 'b']);
    });
  });

  group('availableDestinations', () {
    test('is empty when nothing is stored', () {
      expect(storage.availableDestinations, isEmpty);
    });

    test('round trips every kind of destination', () {
      final destinations = [
        const Destination.unknown(),
        const Destination.notAvailable(),
        TestFactory.fixedDestination(),
        TestFactory.phoneAccount(isOnline: false),
      ];

      storage.availableDestinations = destinations;

      expect(storage.availableDestinations, destinations);
    });
  });

  group('currentColltactTab', () {
    test('is null when nothing is stored', () {
      expect(storage.currentColltactTab, isNull);
    });

    test('round trips every tab', () {
      for (final tab in ColltactTab.values) {
        storage.currentColltactTab = tab;

        expect(storage.currentColltactTab, tab);
      }
    });

    test('is null for an unknown stored tab', () async {
      await createStorage({'current_colltact_tab': 'removedTab'});

      expect(storage.currentColltactTab, isNull);
    });

    test('is removed when set to null', () {
      storage
        ..currentColltactTab = ColltactTab.colleagues
        ..currentColltactTab = null;

      expect(preferences.containsKey('current_colltact_tab'), isFalse);
    });
  });

  group('recentOutgoingNumbers', () {
    test('is empty when nothing is stored', () {
      expect(storage.recentOutgoingNumbers, isEmpty);
    });

    test('round trips numbers including descriptions', () {
      final numbers = [
        TestFactory.outgoingNumber(description: 'Sales'),
        TestFactory.outgoingNumber(),
      ];

      storage.recentOutgoingNumbers = numbers;

      final stored = storage.recentOutgoingNumbers.toList();
      expect(stored, numbers);
      expect(stored.first.descriptionOrEmpty, 'Sales');
    });

    test('reads numbers stored as plain strings', () async {
      await createStorage({
        'recent_outgoing_numbers': jsonEncode([
          TestFactory.mobileNumber,
          'suppressed',
        ]),
      });

      expect(storage.recentOutgoingNumbers.toList(), [
        const OutgoingNumber.unsuppressed(TestFactory.mobileNumber),
        const OutgoingNumber.suppressed(),
      ]);
    });
  });

  test('clear removes every stored value', () async {
    storage
      ..user = TestFactory.user()
      ..pushToken = 'token'
      ..hasCompletedOnboarding = true;

    await storage.clear();

    expect(storage.user, isNull);
    expect(storage.pushToken, isNull);
    expect(storage.hasCompletedOnboarding, isFalse);
  });
}
