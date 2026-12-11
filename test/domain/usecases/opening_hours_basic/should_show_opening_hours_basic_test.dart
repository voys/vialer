import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/domain/usecases/opening_hours_basic/should_show_opening_hours_basic.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('shows opening hours with permission to change them', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(permissions: {Permission.canChangeOpeningHours}),
    );

    expect(ShouldShowOpeningHoursBasic()(), isTrue);
  });

  test('hides opening hours without permission to change them', () async {
    await registerInMemoryStorage(
      user: TestFactory.user(permissions: {Permission.canViewDialPlans}),
    );

    expect(ShouldShowOpeningHoursBasic()(), isFalse);
  });
}
