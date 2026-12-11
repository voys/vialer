import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../../domain/usecases/user/settings/change_setting_dependencies.dart';
import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockUserPermissionsRepository repository;
  late User user;

  setUp(() async {
    repository = MockUserPermissionsRepository();
    registerMock<UserPermissionsRepository>(repository);
    registerChangeSettingDependencies();
    user = TestFactory.user(permissions: {Permission.canViewStats});
    await registerInMemoryStorage(user: user);
  });

  Future<Permissions> refreshWith(List<VoipgridPermission> granted) async {
    when(
      repository.getGrantedPermissions(user: anyNamed('user')),
    ).thenAnswer((_) async => granted);

    final mutator = await const RefreshVoipgridUserPermissions()(user);

    return mutator(user).permissions;
  }

  test('maps every granted permission to an app permission', () async {
    final permissions = await refreshWith([
      VoipgridPermission.clientCalls,
      VoipgridPermission.changeMobileNumberFallback,
      VoipgridPermission.viewVoicemail,
      VoipgridPermission.changeVoipAccount,
      VoipgridPermission.listUsers,
      VoipgridPermission.listVoipAccounts,
      VoipgridPermission.viewRouting,
      VoipgridPermission.viewStats,
      VoipgridPermission.changeOpeningHours,
      VoipgridPermission.changeAppAccount,
    ]);

    expect(permissions, {
      Permission.canSeeClientCalls,
      Permission.canChangeMobileNumberFallback,
      Permission.canViewVoicemailAccounts,
      Permission.canChangeOutgoingNumber,
      Permission.canViewColleagues,
      Permission.canViewVoipAccounts,
      Permission.canViewDialPlans,
      Permission.canViewStats,
      Permission.canChangeOpeningHours,
      Permission.canChangeAppAccount,
    });
  });

  test('replaces rather than adds to the previous permissions', () async {
    expect(await refreshWith([]), isEmpty);
  });

  test('ignores granted permissions the app has no use for', () async {
    expect(
      await refreshWith([VoipgridPermission.viewMobileNumberFallback]),
      isEmpty,
    );
  });

  test('allows a temporary redirect when voicemail can be viewed', () async {
    expect(
      await refreshWith([
        VoipgridPermission.temporaryRedirect,
        VoipgridPermission.viewVoicemail,
      ]),
      {
        Permission.canChangeTemporaryRedirect,
        Permission.canViewVoicemailAccounts,
      },
    );
  });

  test('disallows a temporary redirect without voicemail access', () async {
    expect(await refreshWith([VoipgridPermission.temporaryRedirect]), isEmpty);
  });

  test('keeps the permissions when they cannot be retrieved', () async {
    when(
      repository.getGrantedPermissions(user: anyNamed('user')),
    ).thenAnswer((_) async => throw UnableToRetrievePermissionsException());

    final mutator = await const RefreshVoipgridUserPermissions()(user);

    expect(mutator(user), same(user));
  });

  test('lets other failures through', () async {
    when(
      repository.getGrantedPermissions(user: anyNamed('user')),
    ).thenAnswer((_) async => throw Exception('offline'));

    expect(const RefreshVoipgridUserPermissions()(user), throwsException);
  });

  group('client calls', () {
    test('are hidden when the permission was taken away', () async {
      await user.settings.change(AppSetting.showClientCalls, true);

      await refreshWith([]);
      await pumpEventQueue();

      expect(user.settings.get(AppSetting.showClientCalls), false);
    });

    test('stay shown with permission to see them', () async {
      await user.settings.change(AppSetting.showClientCalls, true);

      await refreshWith([VoipgridPermission.clientCalls]);
      await pumpEventQueue();

      expect(user.settings.get(AppSetting.showClientCalls), true);
    });
  });
}
