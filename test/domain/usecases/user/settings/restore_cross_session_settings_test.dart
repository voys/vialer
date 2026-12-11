import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/setting_changed.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/user/settings/restore_cross_session_settings.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'change_setting_dependencies.dart';

void main() {
  late User user;
  late MockVoipRepository voip;
  late List<EventBusEvent> events;

  setUp(() async {
    user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    events = [];
    registerEventBus().stream.listen(events.add);
    registerChangeSettingDependencies();
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
  });

  test('reapplies the side effects of stored settings', () async {
    await user.settings.change(CallSetting.usePhoneRingtone, true);

    await RestoreCrossSessionSettings()(user);

    verify(voip.refreshPreferences(any));
  });

  test('only restores preserved settings that were stored', () async {
    await user.settings.change(AppSetting.showClientCalls, true);
    await user.settings.change(
      CallSetting.mobileNumber,
      TestFactory.mobileNumber,
    );

    await RestoreCrossSessionSettings()(user);
    await pumpEventQueue();

    expect(
      events.whereType<SettingChangedEvent>().map((event) => event.key),
      [AppSetting.showClientCalls],
    );
    verifyNever(voip.refreshPreferences(any));
  });

  test('keeps the stored values', () async {
    await user.settings.change(AppSetting.showClientCalls, true);

    await RestoreCrossSessionSettings()(user);

    expect(user.settings.get(AppSetting.showClientCalls), true);
  });
}
