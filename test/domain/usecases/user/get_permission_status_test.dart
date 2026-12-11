import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/user/get_permission_status.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockPermissionRepository permissions;
  late MockContactRepository contacts;

  setUp(() {
    permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
    contacts = MockContactRepository();
    registerMock<ContactRepository>(contacts);
  });

  void respondWith(Permission permission, PermissionStatus status) => when(
    permissions.getPermissionStatus(permission),
  ).thenAnswer((_) async => status);

  test('returns the status of the permission', () async {
    respondWith(Permission.microphone, PermissionStatus.permanentlyDenied);

    expect(
      await GetPermissionStatusUseCase()(permission: Permission.microphone),
      PermissionStatus.permanentlyDenied,
    );
  });

  for (final status in [
    PermissionStatus.denied,
    PermissionStatus.permanentlyDenied,
    PermissionStatus.restricted,
    PermissionStatus.undetermined,
  ]) {
    test(
      'cleans up cached contacts when contacts are ${status.name}',
      () async {
        respondWith(Permission.contacts, status);

        await GetPermissionStatusUseCase()(permission: Permission.contacts);

        verify(contacts.cleanUp());
      },
    );
  }

  for (final status in [PermissionStatus.granted, PermissionStatus.limited]) {
    test('keeps cached contacts when contacts are ${status.name}', () async {
      respondWith(Permission.contacts, status);

      await GetPermissionStatusUseCase()(permission: Permission.contacts);

      verifyNever(contacts.cleanUp());
    });
  }

  test('keeps cached contacts when another permission is denied', () async {
    respondWith(Permission.microphone, PermissionStatus.denied);

    await GetPermissionStatusUseCase()(permission: Permission.microphone);

    verifyNever(contacts.cleanUp());
  });
}
