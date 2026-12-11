import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late MockStorageRepository storage;
  late UserPermissionsRepository repository;

  final user = TestFactory.user();

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    storage = MockStorageRepository();
    repository = UserPermissionsRepository(service, storage);
  });

  void stubPermissions(List<dynamic> permissions) =>
      when(service.getVoipgridPermissions()).thenAnswer(
        (_) async => successResponse({'permissions': permissions}),
      );

  test('maps every known permission', () async {
    stubPermissions([
      'cdr.view_record',
      'permission.change_user',
      'business_availability.change_temporary_redirect',
      'voicemail.view_voicemail',
      'phoneaccount.change_phoneaccount',
      'phoneaccount.list_api_voipaccount_basic_info',
      'permission.list_api_user_basic_info',
      'routing.view_routing',
      'stats.view_stats',
      'openinghours.change_openinghoursgroup',
      'appaccount.change_appaccount',
    ]);

    final permissions = await repository.getGrantedPermissions(user: user);

    expect(permissions, [
      VoipgridPermission.clientCalls,
      VoipgridPermission.changeMobileNumberFallback,
      VoipgridPermission.temporaryRedirect,
      VoipgridPermission.viewVoicemail,
      VoipgridPermission.changeVoipAccount,
      VoipgridPermission.listVoipAccounts,
      VoipgridPermission.listUsers,
      VoipgridPermission.viewRouting,
      VoipgridPermission.viewStats,
      VoipgridPermission.changeOpeningHours,
      VoipgridPermission.changeAppAccount,
    ]);
  });

  test('ignores unknown permissions', () async {
    stubPermissions(['some.new_permission', 'stats.view_stats', null]);

    expect(
      await repository.getGrantedPermissions(user: user),
      [VoipgridPermission.viewStats],
    );
  });

  test('stores the raw permissions sorted for metrics', () async {
    stubPermissions(['stats.view_stats', 'some.new_permission', null]);

    await repository.getGrantedPermissions(user: user);

    verify(
      storage.grantedVoipgridPermissions = [
        'some.new_permission',
        'stats.view_stats',
      ],
    );
  });

  test('is empty when no permissions are granted', () async {
    stubPermissions([]);

    expect(await repository.getGrantedPermissions(user: user), isEmpty);
  });

  test('throws when the request fails', () async {
    when(
      service.getVoipgridPermissions(),
    ).thenAnswer((_) async => errorResponse(500));

    expect(
      repository.getGrantedPermissions(user: user),
      throwsA(isA<UnableToRetrievePermissionsException>()),
    );
    verifyNever(storage.grantedVoipgridPermissions = any);
  });
}
