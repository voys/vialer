import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/API/resgate/get_resgate_authentication.dart';
import 'package:vialer/domain/usecases/user/get_brand.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('is null when not logged in', () async {
    await registerInMemoryStorage();

    expect(GetResgateAuthentication()(), isNull);
  });

  test('is null when logged in but not onboarded', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    expect(GetResgateAuthentication()(), isNull);
  });

  test('uses the token of the onboarded user', () async {
    final storage = await registerInMemoryStorage(
      user: TestFactory.user(token: 'user-token'),
    );
    storage.hasCompletedOnboarding = true;

    expect(
      GetResgateAuthentication()(),
      ResgateAuthentication(url: GetBrand()().resgateUrl, token: 'user-token'),
    );
  });
}
