import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/domain/usecases/relations/colleagues/get_cached_colleagues.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('returns the cached colleagues', () async {
    final colleagues = [
      TestFactory.colleague(),
      TestFactory.unconnectedVoipAccount(),
    ];
    final repository = MockColleaguesRepository();
    registerMock<ColleaguesRepository>(repository);
    when(repository.getColleaguesFromCache()).thenReturn(colleagues);

    expect(await GetCachedColleagues()(), colleagues);
    verifyNever(repository.fetchColleagues(any));
  });
}
