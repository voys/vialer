import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/onboarding/is_onboarded.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('is true for a logged-in user who completed onboarding', () async {
    final storage = await registerInMemoryStorage(user: TestFactory.user());
    storage.hasCompletedOnboarding = true;

    expect(IsOnboarded()(), isTrue);
  });

  test('is false while the user is still onboarding', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    expect(IsOnboarded()(), isFalse);
  });

  test('is false when nobody is logged in', () async {
    final storage = await registerInMemoryStorage();
    storage.hasCompletedOnboarding = true;

    expect(IsOnboarded()(), isFalse);
  });
}
