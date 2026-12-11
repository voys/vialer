import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_opening_hours_modules.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/opening_hours_basic/opening_hours_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockOpeningHoursRepository repository;

  setUp(() {
    repository = MockOpeningHoursRepository();
    registerMock<OpeningHoursRepository>(repository);
  });

  test('replaces the opening hours modules of the client', () async {
    final user = TestFactory.user(
      permissions: {Permission.canChangeOpeningHours},
    );
    await registerInMemoryStorage(user: user);
    final modules = [TestFactory.openingHoursModule()];
    when(
      repository.getModules(user: anyNamed('user')),
    ).thenAnswer((_) async => modules);

    final mutator = await const RefreshClientOpeningHoursModules()(user);

    expect(mutator(user).client.openingHoursModules, modules);
    verify(
      repository.getModules(
        user: argThat(
          isA<User>().having((u) => u.uuid, 'uuid', user.uuid),
          named: 'user',
        ),
      ),
    );
  });

  test('does nothing without permission to change opening hours', () async {
    final user = TestFactory.user();

    final mutator = await const RefreshClientOpeningHoursModules()(user);

    expect(mutator(user), same(user));
    verifyNever(repository.getModules(user: anyNamed('user')));
  });
}
