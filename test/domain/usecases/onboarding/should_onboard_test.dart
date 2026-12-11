import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/onboarding/should_onboard.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('is true when nobody is logged in', () async {
    await registerInMemoryStorage();

    expect(ShouldOnboard()(), isTrue);
  });

  test('is false when a user is logged in', () async {
    await registerInMemoryStorage(user: TestFactory.user());

    expect(ShouldOnboard()(), isFalse);
  });
}
