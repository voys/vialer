import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/onboarding/apply_onboarding_migration.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('marks onboarding complete for a logged-in user upgrading', () async {
    final storage = await registerInMemoryStorage(user: TestFactory.user());

    ApplyOnboardingMigration()();

    expect(storage.hasCompletedOnboardingOrNull, isTrue);
  });

  test('marks onboarding incomplete when nobody is logged in', () async {
    final storage = await registerInMemoryStorage();

    ApplyOnboardingMigration()();

    expect(storage.hasCompletedOnboardingOrNull, isFalse);
  });

  test('leaves onboarding that was already tracked alone', () async {
    final storage = await registerInMemoryStorage(user: TestFactory.user());
    storage.hasCompletedOnboarding = false;

    ApplyOnboardingMigration()();

    expect(storage.hasCompletedOnboardingOrNull, isFalse);
  });
}
