import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/setting_changed.dart';

import '../../../../utils/dependency_locator.dart';

void main() {
  test('onSettingChange only reports changes of the given key', () async {
    final eventBus = registerEventBus();
    final changes = <(bool, bool)>[];

    final subscription = eventBus.stream.onSettingChange<bool>(
      AppSetting.remoteLogging,
      (oldValue, value) => changes.add((oldValue, value)),
    );
    eventBus
      ..broadcast(
        const SettingChangedEvent(AppSetting.showSurveys, true, false),
      )
      ..broadcast(
        const SettingChangedEvent(AppSetting.remoteLogging, false, true),
      )
      ..broadcast(const SettingChangedEvent(CallSetting.useVoip, true, false));
    await pumpEventQueue();
    await subscription.cancel();

    expect(changes, [(false, true)]);
  });

  test('onSettingChange works without a data callback', () async {
    final eventBus = registerEventBus();

    final subscription = eventBus.stream.onSettingChange<bool>(
      AppSetting.remoteLogging,
      null,
    );
    eventBus.broadcast(
      const SettingChangedEvent(AppSetting.remoteLogging, false, true),
    );
    await pumpEventQueue();

    await subscription.cancel();
  });
}
