import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/domain/usecases/relations/colleagues/update_cached_colleagues.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('replaces the cached colleagues', () async {
    final colleagues = [TestFactory.colleague()];
    final repository = MockColleaguesRepository();
    registerMock<ColleaguesRepository>(repository);

    await UpdateCachedColleagues()(colleagues);

    verify(repository.updateColleaguesCache(colleagues)).called(1);
  });
}
