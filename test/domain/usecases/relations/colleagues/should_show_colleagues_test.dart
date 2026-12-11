import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/domain/usecases/relations/colleagues/should_show_colleagues.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('shows colleagues with permission to view them', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(permissions: {Permission.canViewColleagues}),
    );

    expect(ShouldShowColleagues()(), isTrue);
  });

  test('hides colleagues without permission to view them', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(permissions: {Permission.canSeeClientCalls}),
    );

    expect(ShouldShowColleagues()(), isFalse);
  });

  test('hides colleagues when logged out', () async {
    await registerInMemoryStorage();

    expect(ShouldShowColleagues()(), isFalse);
  });
}
