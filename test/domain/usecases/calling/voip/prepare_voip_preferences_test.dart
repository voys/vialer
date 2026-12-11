import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/calling/voip/prepare_voip_preferences.dart';
import 'package:vialer/domain/usecases/user/get_logged_in_user.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  setUp(() => registerInMemoryStorage(user: TestFactory.user()));

  PrepareVoipPreferences createUseCase() =>
      PrepareVoipPreferences(GetLoggedInUserUseCase());

  test('uses the defaults when nothing was changed', () async {
    expect(
      await createUseCase()(),
      const Preferences(
        useApplicationProvidedRingtone: true,
        showCallsInNativeRecents: true,
      ),
    );
  });

  test('reflects the settings of the user', () async {
    final settings = dependencyLocator<SettingsRepository>();
    await settings.change(CallSetting.usePhoneRingtone, true);
    await settings.change(AppSetting.showCallsInNativeRecents, false);
    await settings.change(AppSetting.enableAdvancedVoipLogging, true);

    expect(
      await createUseCase()(),
      const Preferences(
        useApplicationProvidedRingtone: false,
        showCallsInNativeRecents: false,
        enableAdvancedLogging: true,
      ),
    );
  });
}
