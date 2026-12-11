import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/permissions/no_permission.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/colltacts/get_contacts.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockContactRepository contacts;
  late MockPermissionRepository permissions;

  setUp(() {
    contacts = MockContactRepository();
    registerMock<ContactRepository>(contacts);
    permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
  });

  void givenPermission(PermissionStatus status) => when(
    permissions.getPermissionStatus(Permission.contacts),
  ).thenAnswer((_) async => status);

  for (final status in [PermissionStatus.granted, PermissionStatus.limited]) {
    test('returns the contacts when access is ${status.name}', () async {
      final expected = [TestFactory.contact(), TestFactory.contact()];
      givenPermission(status);
      when(
        contacts.getContacts(latest: anyNamed('latest')),
      ).thenAnswer((_) async => expected);

      expect(await GetContactsUseCase()(), expected);
      verifyNever(contacts.cleanUp());
    });
  }

  for (final status in [
    PermissionStatus.denied,
    PermissionStatus.permanentlyDenied,
    PermissionStatus.restricted,
    PermissionStatus.undetermined,
  ]) {
    test('cleans up and throws when access is ${status.name}', () async {
      givenPermission(status);

      await expectLater(
        GetContactsUseCase()(),
        throwsA(isA<NoPermissionException>()),
      );

      verify(contacts.cleanUp()).called(1);
      verifyNever(contacts.getContacts(latest: anyNamed('latest')));
    });
  }

  test('asks for the cached contacts when not asking for the latest', () async {
    givenPermission(PermissionStatus.granted);

    await GetContactsUseCase()(latest: false);

    verify(contacts.getContacts()).called(1);
  });
}
