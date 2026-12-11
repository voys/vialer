import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/user/settings/import_legacy_settings.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  Future<SharedPreferences> registerLegacyUser(
    Map<String, dynamic> json,
  ) async {
    await registerInMemoryStorage(values: {'system_user': jsonEncode(json)});
    return dependencyLocator<SharedPreferences>();
  }

  test('does nothing without a stored user', () async {
    await registerInMemoryStorage();

    await ImportLegacySettings()();

    expect(dependencyLocator<SharedPreferences>().getKeys(), isEmpty);
  });

  test('does nothing when the user has no legacy settings', () async {
    final preferences = await registerLegacyUser({'uuid': 'abc'});

    await ImportLegacySettings()();

    expect(preferences.getKeys(), {'system_user'});
  });

  test('imports legacy settings so they can be read again', () async {
    await registerLegacyUser({
      'settings': {
        'AppSetting.showClientCalls': true,
        'CallSetting.destination': 12,
      },
    });

    await ImportLegacySettings()();

    final settings = TestFactory.user().settings;
    expect(settings.get(AppSetting.showClientCalls), true);
    expect(settings.get(CallSetting.destination), 12);
  });
}
