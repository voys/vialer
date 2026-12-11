import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/user/get_logged_in_user.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('returns the stored user', () async {
    final user = TestFactory.user();
    await registerInMemoryStorage(user: user);

    expect(GetLoggedInUserUseCase()().uuid, user.uuid);
  });

  test('throws when nobody is logged in', () async {
    await registerInMemoryStorage();

    expect(() => GetLoggedInUserUseCase()(), throwsA(isA<TypeError>()));
  });
}
