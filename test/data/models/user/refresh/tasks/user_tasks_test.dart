import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/app_account.dart';
import 'package:vialer/data/models/user/refresh/tasks/user_has_feature_announcements.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/business_insights/feature_announcements/feature_announcements_repository.dart';
import 'package:vialer/data/repositories/calling/voip/app_account_repository.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/dependency_locator.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  group('RefreshAppAccount', () {
    late MockAppAccountRepository repository;
    late MockAuthRepository auth;

    setUp(() {
      repository = MockAppAccountRepository();
      auth = MockAuthRepository();
      registerMock<AppAccountRepository>(repository);
      registerMock<AuthRepository>(auth);
    });

    test('stores the fetched app account', () async {
      final appAccount = TestFactory.appAccount();
      when(repository.get()).thenAnswer((_) async => appAccount);
      final user = TestFactory.user();

      final mutator = await const RefreshAppAccount()(user);

      expect(mutator(user).appAccount, appAccount);
      verifyNever(
        auth.updateAppAccount(
          useEncryption: anyNamed('useEncryption'),
          useOpus: anyNamed('useOpus'),
        ),
      );
    });

    test('removes the app account when there is none', () async {
      final user = TestFactory.user(appAccount: TestFactory.appAccount());

      final mutator = await const RefreshAppAccount()(user);

      expect(mutator(user).appAccount, isNull);
    });

    test('turns on encryption and opus when either is off', () async {
      for (final appAccount in [
        TestFactory.appAccount(useEncryption: false),
        TestFactory.appAccount(useOpus: false),
      ]) {
        when(repository.get()).thenAnswer((_) async => appAccount);

        await const RefreshAppAccount()(TestFactory.user());

        verify(
          auth.updateAppAccount(useEncryption: true, useOpus: true),
        ).called(1);
      }
    });
  });

  group('RefreshVoipgridUserPermissions', () {
    late MockUserPermissionsRepository repository;

    setUp(() async {
      repository = MockUserPermissionsRepository();
      registerMock<UserPermissionsRepository>(repository);
      await registerInMemoryStorage();
    });

    Future<Permissions> refresh(List<VoipgridPermission> granted) async {
      when(
        repository.getGrantedPermissions(user: anyNamed('user')),
      ).thenAnswer((_) async => granted);
      final user = TestFactory.user();

      final mutator = await const RefreshVoipgridUserPermissions()(user);

      return mutator(user).permissions;
    }

    test('maps every voipgrid permission to an app permission', () async {
      expect(
        await refresh([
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
        ]),
        {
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
        },
      );
    });

    test('grants temporary redirects only with voicemail access', () async {
      expect(
        await refresh([
          VoipgridPermission.clientCalls,
          VoipgridPermission.temporaryRedirect,
        ]),
        {Permission.canSeeClientCalls},
      );
      expect(
        await refresh([
          VoipgridPermission.clientCalls,
          VoipgridPermission.temporaryRedirect,
          VoipgridPermission.viewVoicemail,
        ]),
        {
          Permission.canSeeClientCalls,
          Permission.canViewVoicemailAccounts,
          Permission.canChangeTemporaryRedirect,
        },
      );
    });

    test('ignores permissions the app does not use', () async {
      expect(
        await refresh([
          VoipgridPermission.clientCalls,
          VoipgridPermission.viewMobileNumberFallback,
        ]),
        {Permission.canSeeClientCalls},
      );
    });

    test('keeps the current permissions when they cannot be fetched', () async {
      when(
        repository.getGrantedPermissions(user: anyNamed('user')),
      ).thenThrow(UnableToRetrievePermissionsException());
      final user = TestFactory.user(
        permissions: {Permission.canViewColleagues},
      );

      final mutator = await const RefreshVoipgridUserPermissions()(user);

      expect(mutator(user), user);
    });
  });

  group('RefreshUserHasUnreadFeatureAnnouncements', () {
    late MockFeatureAnnouncementsRepository repository;
    late SettingsRepository settings;

    setUp(() async {
      repository = MockFeatureAnnouncementsRepository();
      registerMock<FeatureAnnouncementsRepository>(repository);
      await registerInMemoryStorage(user: TestFactory.user());
      settings = dependencyLocator<SettingsRepository>();
    });

    test('stores whether there are unread announcements', () async {
      when(
        repository.hasUnreadFeatureAnnouncements(),
      ).thenAnswer((_) async => true);
      final user = TestFactory.user();

      final mutator = await const RefreshUserHasUnreadFeatureAnnouncements()(
        user,
      );

      expect(mutator(user), user);
      expect(settings.get(AppSetting.hasUnreadFeatureAnnouncements), isTrue);
    });

    test('changes nothing when fetching fails', () async {
      when(
        repository.hasUnreadFeatureAnnouncements(),
      ).thenThrow(Exception('offline'));

      await const RefreshUserHasUnreadFeatureAnnouncements()(
        TestFactory.user(),
      );

      expect(
        settings.has(AppSetting.hasUnreadFeatureAnnouncements),
        isFalse,
      );
    });
  });
}
