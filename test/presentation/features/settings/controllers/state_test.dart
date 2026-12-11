import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/presentation/features/settings/controllers/state.dart';

import '../../../../test_factory.dart';
import '../settings_test_helpers.dart';

void main() {
  test('defaults to only the not available destination', () async {
    final state = SettingsState(user: await registerUserWithSettings());

    expect(state.availableDestinations, [const Destination.notAvailable()]);
    expect(state.isApplyingChanges, isFalse);
    expect(state.isRateLimited, isFalse);
    expect(state.recentOutgoingNumbers, isEmpty);
  });

  group('showTroubleshooting', () {
    test('is hidden by default', () async {
      final state = SettingsState(user: await registerUserWithSettings());

      expect(state.showTroubleshooting, isFalse);
    });

    test('follows the stored setting', () async {
      final user = await registerUserWithSettings(
        settings: {AppSetting.showTroubleshooting: true},
      );

      expect(SettingsState(user: user).showTroubleshooting, isTrue);
    });
  });

  group('showDnd', () {
    test('is shown for a VoIP user with VoIP enabled', () async {
      final user = await registerUserWithSettings(
        user: TestFactory.user(appAccount: TestFactory.appAccount()),
        settings: {CallSetting.useVoip: true},
      );

      expect(SettingsState(user: user).showDnd, isTrue);
    });

    test('is hidden when VoIP is disabled', () async {
      final user = await registerUserWithSettings(
        user: TestFactory.user(appAccount: TestFactory.appAccount()),
        settings: {CallSetting.useVoip: false},
      );

      expect(SettingsState(user: user).showDnd, isFalse);
    });

    test('is hidden for a user without an app account', () async {
      final user = await registerUserWithSettings(
        settings: {CallSetting.useVoip: true},
      );

      expect(SettingsState(user: user).showDnd, isFalse);
    });

    test('is hidden for an app account without a SIP user id', () async {
      final user = await registerUserWithSettings(
        user: TestFactory.user(
          appAccount: TestFactory.appAccount(sipUserId: ' '),
        ),
      );

      expect(SettingsState(user: user).showDnd, isFalse);
    });
  });

  group('shouldAllowRemoteSettings', () {
    for (final (isApplyingChanges, isRateLimited, expected) in [
      (false, false, true),
      (true, false, false),
      (false, true, false),
      (true, true, false),
    ]) {
      test(
        'is $expected when applying changes is $isApplyingChanges and '
        'rate limited is $isRateLimited',
        () async {
          final state = SettingsState(
            user: await registerUserWithSettings(),
            isApplyingChanges: isApplyingChanges,
            isRateLimited: isRateLimited,
          );

          expect(state.shouldAllowRemoteSettings, expected);
        },
      );
    }
  });

  group('withChanged', () {
    test('replaces the user and keeps everything else', () async {
      final newUser = TestFactory.user();
      final state = SettingsState(
        user: await registerUserWithSettings(),
        hasIgnoreBatteryOptimizationsPermission: true,
        isRateLimited: true,
        availableDestinations: [TestFactory.phoneAccount()],
      );

      final changed = state.withChanged(newUser);

      expect(changed.user, newUser);
      expect(changed.hasIgnoreBatteryOptimizationsPermission, isTrue);
      expect(changed.isRateLimited, isTrue);
      expect(changed.availableDestinations, state.availableDestinations);
    });

    test('stops applying changes unless told otherwise', () async {
      final user = await registerUserWithSettings();
      final state = SettingsState(user: user, isApplyingChanges: true);

      expect(state.withChanged(user).isApplyingChanges, isFalse);
      expect(
        state.withChanged(user, isApplyingChanges: true).isApplyingChanges,
        isTrue,
      );
    });
  });
}
