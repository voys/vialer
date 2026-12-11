import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/user/get_stored_user.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('returns the user from storage', () {
    final user = TestFactory.user();
    final storage = registerMock<StorageRepository>(MockStorageRepository());
    when(storage.user).thenReturn(user);

    expect(GetStoredUserUseCase()(), user);
  });

  test('returns null when no user is stored', () {
    registerMock<StorageRepository>(MockStorageRepository());

    expect(GetStoredUserUseCase()(), isNull);
  });

  test('reads a user that was written to real storage', () async {
    final user = TestFactory.user(appAccount: TestFactory.appAccount());
    final storage = await registerInMemoryStorage();
    storage.user = user;

    final storedUser = GetStoredUserUseCase()()!;
    expect(storedUser.uuid, user.uuid);
    expect(storedUser.appAccount, user.appAccount);
  });
}
