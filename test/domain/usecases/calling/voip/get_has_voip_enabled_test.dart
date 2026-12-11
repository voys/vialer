import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/calling/voip/get_has_voip_enabled.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('is enabled for a user with an app account by default', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(appAccount: TestFactory.appAccount()),
    );

    expect(GetHasVoipEnabledUseCase()(), isTrue);
  });

  test('is disabled when the user turned voip off', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(appAccount: TestFactory.appAccount()),
    );
    await dependencyLocator<SettingsRepository>().change(
      CallSetting.useVoip,
      false,
    );

    expect(GetHasVoipEnabledUseCase()(), isFalse);
  });

  test('is disabled for a user without an app account', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    expect(GetHasVoipEnabledUseCase()(), isFalse);
  });

  test('is disabled for an app account without a SIP user id', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(
        appAccount: TestFactory.appAccount(sipUserId: ' '),
      ),
    );

    expect(GetHasVoipEnabledUseCase()(), isFalse);
  });
}
