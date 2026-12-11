import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/get_shared_contacts.dart';
import 'package:vialer/domain/usecases/user/get_logged_in_user.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockSharedContactsRepository sharedContacts;
  late StorageRepository storage;
  late User user;
  late GetSharedContactsUseCase getSharedContacts;

  setUp(() async {
    user = TestFactory.user();
    storage = await registerInMemoryStorage(user: user);
    sharedContacts = MockSharedContactsRepository();
    getSharedContacts = GetSharedContactsUseCase(
      sharedContacts,
      storage,
      GetLoggedInUserUseCase(),
    );
  });

  List<String?> idsOf(List<SharedContact> contacts) =>
      contacts.map((contact) => contact.id).toList();

  void givenRemote(List<SharedContact> contacts) => when(
    sharedContacts.getSharedContacts(any),
  ).thenAnswer((_) async => contacts);

  test('returns the cached shared contacts without fetching', () async {
    final cached = [TestFactory.sharedContact()];
    storage.sharedContacts = cached;

    expect(idsOf(await getSharedContacts()), idsOf(cached));
    verifyZeroInteractions(sharedContacts);
  });

  test('fetches and caches the shared contacts when none are cached', () async {
    final remote = [TestFactory.sharedContact(), TestFactory.sharedContact()];
    givenRemote(remote);

    expect(idsOf(await getSharedContacts()), idsOf(remote));
    expect(idsOf(storage.sharedContacts), idsOf(remote));
    final captured = verify(
      sharedContacts.getSharedContacts(captureAny),
    ).captured;
    expect((captured.single as User).uuid, user.uuid);
  });

  test('fetches despite a cache when forced to', () async {
    storage.sharedContacts = [TestFactory.sharedContact()];
    final remote = [TestFactory.sharedContact()];
    givenRemote(remote);

    final result = await getSharedContacts(forceSharedContactsRefresh: true);

    expect(idsOf(result), idsOf(remote));
    expect(idsOf(storage.sharedContacts), idsOf(remote));
  });

  test('fetches only once for simultaneous requests', () async {
    final remote = Completer<List<SharedContact>>();
    when(
      sharedContacts.getSharedContacts(any),
    ).thenAnswer((_) => remote.future);

    final first = getSharedContacts();
    final second = getSharedContacts();
    final contacts = [TestFactory.sharedContact()];
    remote.complete(contacts);

    expect(idsOf(await first), idsOf(contacts));
    expect(idsOf(await second), idsOf(contacts));
    verify(sharedContacts.getSharedContacts(any)).called(1);
  });

  test('keeps the cache when fetching fails', () async {
    final cached = [TestFactory.sharedContact()];
    storage.sharedContacts = cached;
    when(
      sharedContacts.getSharedContacts(any),
    ).thenAnswer((_) async => throw Exception('offline'));

    await expectLater(
      getSharedContacts(forceSharedContactsRefresh: true),
      throwsException,
    );

    expect(idsOf(storage.sharedContacts), idsOf(cached));
  });
}
