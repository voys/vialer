import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/onboarding/logout_on_incomplete_onboarding.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockVoipRepository voip;

  setUp(() {
    registerEventBus();
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
  });

  test('logs out a user who did not finish onboarding', () async {
    final storage = await registerInMemoryStorage(user: TestFactory.user());

    await LogoutOnIncompleteOnboarding()();
    await pumpEventQueue();

    expect(storage.user, isNull);
    verify(voip.close());
  });

  test('keeps an onboarded user logged in', () async {
    final storage = await registerInMemoryStorage(user: TestFactory.user());
    storage.hasCompletedOnboarding = true;

    await LogoutOnIncompleteOnboarding()();
    await pumpEventQueue();

    expect(storage.user, isNotNull);
    verifyZeroInteractions(voip);
  });

  test('does nothing when nobody is logged in', () async {
    await registerInMemoryStorage();

    await LogoutOnIncompleteOnboarding()();
    await pumpEventQueue();

    verifyZeroInteractions(voip);
  });
}
