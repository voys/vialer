import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/user/settings/clear_and_preserve_cross_session_settings.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late User user;
  late StorageRepository storage;

  setUp(() async {
    user = TestFactory.user();
    storage = await registerInMemoryStorage(user: user);
  });

  test('clears everything stored for the session', () async {
    storage
      ..logs = 'log'
      ..hasCompletedOnboarding = true;

    await ClearStorageAndPreserveCrossSessionSettings()(user);

    expect(storage.user, isNull);
    expect(storage.logs, isNull);
    expect(storage.hasCompletedOnboarding, isFalse);
  });

  test('keeps settings that apply to every session', () async {
    await user.settings.change(AppSetting.showClientCalls, true);
    await user.settings.change(AppSetting.remoteLogging, true);
    await user.settings.change(CallSetting.usePhoneRingtone, true);

    await ClearStorageAndPreserveCrossSessionSettings()(user);

    expect(user.settings.get(AppSetting.showClientCalls), true);
    expect(user.settings.get(AppSetting.remoteLogging), true);
    expect(user.settings.get(CallSetting.usePhoneRingtone), true);
  });

  test('drops settings that belong to the logged-out user', () async {
    await user.settings.change(
      CallSetting.mobileNumber,
      TestFactory.mobileNumber,
    );
    await user.settings.change(CallSetting.destination, 12);

    await ClearStorageAndPreserveCrossSessionSettings()(user);

    expect(user.settings.has(CallSetting.mobileNumber), isFalse);
    expect(user.settings.has(CallSetting.destination), isFalse);
  });

  test(
    'keeps the default of a preserved setting that was never changed',
    () async {
      await ClearStorageAndPreserveCrossSessionSettings()(user);

      expect(user.settings.get(AppSetting.showOnlineColleaguesOnly), true);
    },
  );
}
