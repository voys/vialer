import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/domain/usecases/user/settings/force_update_settings.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('stores every setting', () async {
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);

    await ForceUpdateSettings()({
      AppSetting.showClientCalls: true,
      CallSetting.mobileNumber: TestFactory.mobileNumber,
      CallSetting.destination: 3,
    });

    expect(user.settings.get(AppSetting.showClientCalls), true);
    expect(
      user.settings.get(CallSetting.mobileNumber),
      TestFactory.mobileNumber,
    );
    expect(user.settings.get(CallSetting.destination), 3);
  });
}
