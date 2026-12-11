import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/domain/usecases/relations/colleagues/fetch_colleagues_from_remote.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockColleaguesRepository repository;

  setUp(() {
    repository = MockColleaguesRepository();
    registerMock<ColleaguesRepository>(repository);
  });

  test('fetches the colleagues of the logged in user', () async {
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    final colleagues = [TestFactory.colleague(), TestFactory.colleague()];
    when(
      repository.fetchColleagues(any),
    ).thenAnswer((_) async => colleagues);

    expect(await FetchColleaguesFromRemote()(), colleagues);
    final captured = verify(repository.fetchColleagues(captureAny)).captured;
    expect((captured.single as User).uuid, user.uuid);
  });

  test('returns no colleagues when logged out', () async {
    await registerInMemoryStorage();

    expect(await FetchColleaguesFromRemote()(), isEmpty);
    verifyNever(repository.fetchColleagues(any));
  });

  test('passes on a failure to fetch', () async {
    await registerInMemoryStorage(user: TestFactory.user());
    when(
      repository.fetchColleagues(any),
    ).thenAnswer((_) async => throw Exception('offline'));

    await expectLater(FetchColleaguesFromRemote()(), throwsException);
  });
}
