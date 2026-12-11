import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/opening_hours_basic/opening_hours_repository.dart';
import 'package:vialer/domain/usecases/opening_hours_basic/get_opening_hours_modules.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('returns the opening hours modules of the user', () async {
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    final modules = [
      TestFactory.openingHoursModule(),
      TestFactory.openingHoursModule(),
    ];
    final repository = MockOpeningHoursRepository();
    registerMock<OpeningHoursRepository>(repository);
    when(
      repository.getModules(user: anyNamed('user')),
    ).thenAnswer((_) async => modules);

    expect(await GetOpeningHoursModules()(), modules);
    final captured = verify(
      repository.getModules(user: captureAnyNamed('user')),
    ).captured;
    expect((captured.single as User).uuid, user.uuid);
  });
}
