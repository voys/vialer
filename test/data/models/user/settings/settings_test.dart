import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/appearance.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/settings.dart';

import '../../../../test_factory.dart';

void main() {
  group('SettingKey.fromJson', () {
    test('finds every key by its JSON value', () {
      for (final key in AppSetting.values) {
        expect(SettingKey.fromJson(key.toJson(), AppSetting.values), key);
      }
      for (final key in CallSetting.values) {
        expect(SettingKey.fromJson(key.toJson(), CallSetting.values), key);
      }
    });

    test('is null for a key that no longer exists', () {
      expect(
        SettingKey.fromJson('AppSetting.removedSetting', AppSetting.values),
        isNull,
      );
    });

    test('is null for a key of another setting type', () {
      expect(
        SettingKey.fromJson(
          CallSetting.useVoip.toJson(),
          AppSetting.values,
        ),
        isNull,
      );
    });
  });

  test('toJson includes the enum name to keep keys unique', () {
    expect(AppSetting.remoteLogging.toJson(), 'AppSetting.remoteLogging');
    expect(CallSetting.useVoip.toJson(), 'CallSetting.useVoip');
  });

  // These keys are persisted, changing them loses the user's settings.
  test('shared preferences keys stay the same', () {
    expect(AppSetting.values.map((k) => k.asSharedPreferencesKey()), [
      'app_setting_remote_logging',
      'app_setting_show_dialer_confirm_popup',
      'app_setting_show_surveys',
      'app_setting_show_calls_in_native_recents',
      'app_setting_show_troubleshooting',
      'app_setting_show_client_calls',
      'app_setting_show_online_colleagues_only',
      'app_setting_always_show_caller_name_in_recents',
      'app_setting_has_unread_feature_announcements',
      'app_setting_enable_advanced_voip_logging',
      'app_setting_appearance',
    ]);
    expect(CallSetting.values.map((k) => k.asSharedPreferencesKey()), [
      'call_setting_use_voip',
      'call_setting_outgoing_number',
      'call_setting_mobile_number',
      'call_setting_use_phone_ringtone',
      'call_setting_destination',
      'call_setting_use_mobile_number_as_fallback',
      'call_setting_availability_status',
    ]);
  });

  group('valueType', () {
    test('is the type argument of the setting', () {
      expect(AppSetting.remoteLogging.valueType, bool);
      expect(CallSetting.mobileNumber.valueType, String);
      expect(CallSetting.destination.valueType, int);
      expect(CallSetting.outgoingNumber.valueType, OutgoingNumber);
      expect(
        CallSetting.availabilityStatus.valueType,
        UserAvailabilityStatus,
      );
    });
  });

  group('value JSON', () {
    test('passes primitive values through', () {
      expect(AppSetting.remoteLogging.valueToJson(true), true);
      expect(AppSetting.remoteLogging.valueFromJson(false), false);
      expect(CallSetting.destination.valueToJson(12), 12);
      expect(
        CallSetting.mobileNumber.valueFromJson(TestFactory.mobileNumber),
        TestFactory.mobileNumber,
      );
    });

    test('converts the availability status by name', () {
      expect(
        CallSetting.availabilityStatus.valueToJson(
          UserAvailabilityStatus.doNotDisturb,
        ),
        'doNotDisturb',
      );
      expect(
        CallSetting.availabilityStatus.valueFromJson('availableForColleagues'),
        UserAvailabilityStatus.availableForColleagues,
      );
    });

    test('round trips an outgoing number', () {
      final number = TestFactory.outgoingNumber();

      expect(
        CallSetting.outgoingNumber.valueFromJson(
          CallSetting.outgoingNumber.valueToJson(number),
        ),
        number,
      );
    });

    test('reads a legacy outgoing number stored as a string', () {
      expect(
        CallSetting.outgoingNumber.valueFromJson('suppressed'),
        const OutgoingNumber.suppressed(),
      );
    });
  });

  group('defaultValues', () {
    test('every app setting has a default of its own type', () {
      final defaults = AppSetting.defaultValues;

      expect(defaults.keys, AppSetting.values);
      for (final MapEntry(:key, :value) in defaults.entries) {
        expect(value.runtimeType, key.valueType, reason: '$key');
      }
    });

    test('every call setting has a default of its own type or none', () {
      final defaults = CallSetting.defaultValues;

      expect(defaults.keys, CallSetting.values);
      for (final MapEntry(:key, :value) in defaults.entries) {
        if (value == null) continue;
        expect(value.runtimeType, key.valueType, reason: '$key');
      }
    });

    test('match the documented defaults', () {
      expect(AppSetting.defaultValues, {
        AppSetting.remoteLogging: false,
        AppSetting.showDialerConfirmPopup: true,
        AppSetting.showSurveys: true,
        AppSetting.showCallsInNativeRecents: true,
        AppSetting.showTroubleshooting: false,
        AppSetting.showClientCalls: false,
        AppSetting.showOnlineColleaguesOnly: true,
        AppSetting.alwaysShowCallerNameInRecents: false,
        AppSetting.hasUnreadFeatureAnnouncements: false,
        AppSetting.enableAdvancedVoipLogging: false,
        AppSetting.appearance: Appearance.system,
      });
      expect(CallSetting.defaultValues, {
        CallSetting.useVoip: true,
        CallSetting.outgoingNumber: null,
        CallSetting.mobileNumber: null,
        CallSetting.usePhoneRingtone: false,
        CallSetting.destination: 0,
        CallSetting.useMobileNumberAsFallback: false,
        CallSetting.availabilityStatus: UserAvailabilityStatus.online,
      });
    });
  });
}
