import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/listeners/setting_change_listener.dart';
import 'package:vialer/data/models/user/settings/settings.dart';

import '../../../../../test_factory.dart';

class _Listener extends SettingChangeListener<bool> {
  @override
  final SettingKey<bool> key = AppSetting.remoteLogging;

  @override
  final otherKeys = const [AppSetting.showSurveys];
}

void main() {
  group('shouldHandle', () {
    test('handles its key and other keys', () {
      final listener = _Listener();

      expect(listener.shouldHandle(AppSetting.remoteLogging), isTrue);
      expect(listener.shouldHandle(AppSetting.showSurveys), isTrue);
    });

    test('ignores any other key', () {
      expect(_Listener().shouldHandle(CallSetting.useVoip), isFalse);
    });
  });

  test('applySettingsSideEffects succeeds by default', () async {
    final result = await _Listener().applySettingsSideEffects(
      TestFactory.user(),
      true,
    );

    expect(result, successResult);
  });

  group('changeRemoteValue', () {
    test('fails when the action fails', () async {
      final result = await _Listener().changeRemoteValue(() async => false);

      expect(result.failed, isTrue);
      expect(result.log, isTrue);
      expect(result.sync, isFalse);
    });

    test('succeeds when the action succeeds', () async {
      final result = await _Listener().changeRemoteValue(
        () async => true,
        log: false,
      );

      expect(result.failed, isFalse);
      expect(result.log, isFalse);
    });
  });

  test('asSettingChangeListenResult maps a bool to a result', () {
    expect(true.asSettingChangeListenResult(), successResult);
    expect(false.asSettingChangeListenResult(), failedResult);
    expect(failedResult.failed, isTrue);
    expect(successResult.failed, isFalse);
  });
}
