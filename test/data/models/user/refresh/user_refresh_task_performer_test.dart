import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/models/user/refresh/user_refresh_task_performer.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  group('UserRefreshTaskPerformer', () {
    test('performs the task when permitted', () async {
      final performer = _RenamingPerformer();
      final user = TestFactory.user(permissions: {Permission.canViewStats});

      final mutator = await performer(user);

      expect(performer.performed, isTrue);
      expect(mutator(user).firstName, 'Renamed');
    });

    test(
      'skips the task and leaves the user as is when not permitted',
      () async {
        final performer = _RenamingPerformer();
        final user = TestFactory.user();

        final mutator = await performer(user);

        expect(performer.performed, isFalse);
        expect(mutator(user), same(user));
      },
    );

    test('is permitted by default', () async {
      final performer = _UnrestrictedPerformer();
      final user = TestFactory.user();

      final mutator = await performer(user);

      expect(mutator(user).lastName, 'Unrestricted');
    });
  });

  group('ClientRefreshTaskPerformer', () {
    test('applies the client change to the user it mutates', () async {
      final user = TestFactory.user();
      final mutator = await const _RenamingClientPerformer()(user);

      // Mutators run in sequence, so they must build on the latest user rather
      // than the one the task started with.
      final latest = user.copyWith(firstName: 'Latest');
      final result = mutator(latest);

      expect(result.firstName, 'Latest');
      expect(result.client.name, 'Renamed client');
      expect(result.client.id, user.client.id);
    });
  });

  group('SettingsRefreshTaskPerformer', () {
    test('stores the setting and leaves the user as is', () async {
      final storage = await registerInMemoryStorage();
      final user = TestFactory.user();
      storage.user = user;

      final mutator = await const _SettingsPerformer(value: true)(user);

      expect(mutator(user), same(user));
      expect(user.settings.get(AppSetting.hasUnreadFeatureAnnouncements), true);
    });

    test('changes nothing without a setting to store', () async {
      await registerInMemoryStorage();
      final user = TestFactory.user();

      final mutator = await const _SettingsPerformer(value: null)(user);

      expect(mutator(user), same(user));
      expect(
        user.settings.has(AppSetting.hasUnreadFeatureAnnouncements),
        false,
      );
    });
  });
}

class _RenamingPerformer extends UserRefreshTaskPerformer {
  bool performed = false;

  @override
  Future<UserMutator> performUserRefreshTask(User user) async {
    performed = true;
    return _rename;
  }

  User _rename(User user) => user.copyWith(firstName: 'Renamed');

  @override
  bool isPermitted(Permissions permissions) =>
      permissions.contains(Permission.canViewStats);
}

class _UnrestrictedPerformer extends UserRefreshTaskPerformer {
  @override
  Future<UserMutator> performUserRefreshTask(User user) async => _rename;

  User _rename(User user) => user.copyWith(lastName: 'Unrestricted');
}

class _RenamingClientPerformer extends ClientRefreshTaskPerformer {
  const _RenamingClientPerformer();

  @override
  Future<ClientMutator> performClientRefreshTask(Client client) async =>
      _rename;

  Client _rename(Client client) => client.copyWith(name: 'Renamed client');
}

class _SettingsPerformer extends SettingsRefreshTaskPerformer {
  const _SettingsPerformer({required this.value});

  final bool? value;

  @override
  Future<SettingsMutator> performSettingsRefreshTask(User user) async {
    final value = this.value;
    if (value == null) return null;

    return (user) => (AppSetting.hasUnreadFeatureAnnouncements, value);
  }
}
