import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';

import '../../../../test_factory.dart';

void main() {
  late SharedPreferences preferences;
  late SettingsRepository settings;

  Future<void> createSettings([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    preferences = await SharedPreferences.getInstance();
    settings = SettingsRepository(preferences);
  }

  setUp(createSettings);

  group('defaults', () {
    test('app settings fall back to their defaults', () {
      expect(settings.get(AppSetting.remoteLogging), isFalse);
      expect(settings.get(AppSetting.showDialerConfirmPopup), isTrue);
      expect(settings.get(AppSetting.showSurveys), isTrue);
      expect(settings.get(AppSetting.showCallsInNativeRecents), isTrue);
      expect(settings.get(AppSetting.showTroubleshooting), isFalse);
      expect(settings.get(AppSetting.showClientCalls), isFalse);
      expect(settings.get(AppSetting.showOnlineColleaguesOnly), isTrue);
      expect(settings.get(AppSetting.alwaysShowCallerNameInRecents), isFalse);
      expect(settings.get(AppSetting.hasUnreadFeatureAnnouncements), isFalse);
      expect(settings.get(AppSetting.enableAdvancedVoipLogging), isFalse);
    });

    test('call settings fall back to their defaults', () {
      expect(settings.get(CallSetting.useVoip), isTrue);
      expect(settings.get(CallSetting.usePhoneRingtone), isFalse);
      expect(settings.get(CallSetting.useMobileNumberAsFallback), isFalse);
      expect(
        settings.get(CallSetting.availabilityStatus),
        UserAvailabilityStatus.online,
      );
      expect(
        settings.get(CallSetting.destination),
        const Destination.unknown().identifier,
      );
    });

    test('settings without a default are null', () {
      expect(settings.getOrNull(CallSetting.outgoingNumber), isNull);
      expect(settings.getOrNull(CallSetting.mobileNumber), isNull);
    });

    test('get throws for a setting without a value or default', () {
      expect(() => settings.get(CallSetting.mobileNumber), throwsA(anything));
    });

    test('has is false while only a default exists', () {
      expect(settings.has(AppSetting.remoteLogging), isFalse);
    });
  });

  group('change', () {
    test('stores a bool and has becomes true', () async {
      await settings.change(AppSetting.remoteLogging, true);

      expect(settings.has(AppSetting.remoteLogging), isTrue);
      expect(settings.get(AppSetting.remoteLogging), isTrue);
    });

    test('overrides a default with false', () async {
      await settings.change(AppSetting.showSurveys, false);

      expect(settings.get(AppSetting.showSurveys), isFalse);
    });

    test('stores an int', () async {
      await settings.change(CallSetting.destination, 1234);

      expect(settings.get(CallSetting.destination), 1234);
    });

    test('stores a negative int', () async {
      final notAvailable = const Destination.notAvailable().identifier;

      await settings.change(CallSetting.destination, notAvailable);

      expect(settings.get(CallSetting.destination), notAvailable);
    });

    test('stores a string as is', () async {
      await settings.change(CallSetting.mobileNumber, TestFactory.mobileNumber);

      expect(settings.get(CallSetting.mobileNumber), TestFactory.mobileNumber);
      expect(
        preferences.getString('call_setting_mobile_number'),
        TestFactory.mobileNumber,
      );
    });

    test('stores strings that look like json as strings', () async {
      for (final value in ['', 'true', '123', '"quoted"', '[]']) {
        await settings.change(CallSetting.mobileNumber, value);

        expect(settings.get(CallSetting.mobileNumber), value);
      }
    });

    test('round trips every availability status', () async {
      for (final status in UserAvailabilityStatus.values) {
        await settings.change(CallSetting.availabilityStatus, status);

        expect(settings.get(CallSetting.availabilityStatus), status);
      }
    });

    test('round trips an unsuppressed outgoing number', () async {
      final number = TestFactory.outgoingNumber(description: 'Support');

      await settings.change(CallSetting.outgoingNumber, number);

      final stored = settings.get(CallSetting.outgoingNumber);
      expect(stored, number);
      expect(stored.descriptionOrEmpty, 'Support');
    });

    test('round trips a suppressed outgoing number', () async {
      await settings.change(
        CallSetting.outgoingNumber,
        const OutgoingNumber.suppressed(),
      );

      expect(
        settings.get(CallSetting.outgoingNumber),
        const OutgoingNumber.suppressed(),
      );
    });

    test('keeps settings apart', () async {
      await settings.change(AppSetting.remoteLogging, true);

      expect(settings.has(AppSetting.showSurveys), isFalse);
      expect(settings.get(AppSetting.showSurveys), isTrue);
    });
  });

  group('reads values stored by older versions', () {
    test('a bool stored as a native bool', () async {
      await createSettings({'app_setting_remote_logging': true});

      expect(settings.get(AppSetting.remoteLogging), isTrue);
    });

    test('an int stored as a native int', () async {
      await createSettings({'call_setting_destination': 42});

      expect(settings.get(CallSetting.destination), 42);
    });

    test('an outgoing number stored as a plain string', () async {
      await createSettings({
        'call_setting_outgoing_number': '"${TestFactory.mobileNumber}"',
      });

      expect(
        settings.get(CallSetting.outgoingNumber),
        const OutgoingNumber.unsuppressed(TestFactory.mobileNumber),
      );
    });
  });

  test('stores each setting under a snake cased key', () async {
    await settings.change(AppSetting.alwaysShowCallerNameInRecents, true);
    await settings.change(CallSetting.useMobileNumberAsFallback, true);

    expect(
      preferences.getKeys(),
      {
        'app_setting_always_show_caller_name_in_recents',
        'call_setting_use_mobile_number_as_fallback',
      },
    );
  });
}
