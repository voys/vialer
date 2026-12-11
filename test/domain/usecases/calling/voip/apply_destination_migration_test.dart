import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/calling/voip/apply_destination_migration.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late SharedPreferences preferences;
  late SettingsRepository settings;
  final key = CallSetting.destination.asSharedPreferencesKey();

  setUp(() async {
    await registerInMemoryStorage();
    preferences = dependencyLocator<SharedPreferences>();
    settings = dependencyLocator<SettingsRepository>();
  });

  Future<void> storeLegacy(Destination destination) =>
      preferences.setString(key, jsonEncode(destination.toJson()));

  test('does nothing when no destination is stored', () {
    MigrateDestinationObjectToIdentifier()();

    expect(preferences.containsKey(key), isFalse);
  });

  for (final identifier in ['123', '0', '-1']) {
    test('keeps an already migrated identifier "$identifier"', () async {
      await preferences.setString(key, identifier);

      MigrateDestinationObjectToIdentifier()();

      expect(preferences.getString(key), identifier);
      expect(settings.get(CallSetting.destination), int.parse(identifier));
    });
  }

  test('migrates a stored phone account to its id', () async {
    final phoneAccount = TestFactory.phoneAccount(id: 4321);
    await storeLegacy(phoneAccount);

    MigrateDestinationObjectToIdentifier()();

    expect(settings.get(CallSetting.destination), 4321);
  });

  test('migrates a stored fixed destination to its id', () async {
    await storeLegacy(TestFactory.fixedDestination(id: 987));

    MigrateDestinationObjectToIdentifier()();

    expect(settings.get(CallSetting.destination), 987);
  });

  test('migrates an unknown destination', () async {
    await storeLegacy(const Destination.unknown());

    MigrateDestinationObjectToIdentifier()();

    expect(
      settings.get(CallSetting.destination),
      const Destination.unknown().identifier,
    );
  });

  test('migrates an unavailable destination', () async {
    await storeLegacy(const Destination.notAvailable());

    MigrateDestinationObjectToIdentifier()();

    expect(
      settings.get(CallSetting.destination),
      const Destination.notAvailable().identifier,
    );
  });

  test('leaves the migrated value alone when run again', () async {
    await storeLegacy(TestFactory.phoneAccount(id: 55));

    MigrateDestinationObjectToIdentifier()();
    MigrateDestinationObjectToIdentifier()();

    expect(settings.get(CallSetting.destination), 55);
  });
}
