import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/domain/usecases/authentication/is_authenticated.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('is true for a stored user with a token', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    expect(IsAuthenticated()(), isTrue);
  });

  test('is false without a stored user', () async {
    await registerInMemoryStorage();

    expect(IsAuthenticated()(), isFalse);
  });

  test('is false for a stored user without a token', () async {
    final user = User.fromJson({...TestFactory.user().toJson(), 'token': null});
    await registerInMemoryStorage(user: user);

    expect(IsAuthenticated()(), isFalse);
  });
}
