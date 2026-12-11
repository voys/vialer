import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/authentication/get_is_logged_in_somewhere_else.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockStorageRepository storage;

  setUp(() {
    storage = MockStorageRepository();
    registerMock<StorageRepository>(storage);
  });

  test('reloads storage before reading, as another isolate sets it', () async {
    when(storage.isLoggedInSomewhereElse).thenReturn(true);

    expect(await GetIsLoggedInSomewhereElseUseCase()(), isTrue);
    verifyInOrder([storage.reload(), storage.isLoggedInSomewhereElse]);
  });

  test('returns false when it was never set', () async {
    expect(await GetIsLoggedInSomewhereElseUseCase()(), isFalse);
  });
}
