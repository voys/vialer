import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/authentication/unauthorized_api_response.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/domain/usecases/authentication/logout_on_unauthorized_response.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late StorageRepository storage;
  late MockVoipRepository voip;

  setUp(() async {
    registerEventBus();
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    storage = await registerInMemoryStorage(user: TestFactory.user());
    storage.hasCompletedOnboarding = true;
  });

  UnauthorizedApiResponseEvent eventFor(String url) =>
      UnauthorizedApiResponseEvent(url: url, statusCode: 401);

  for (final url in [
    'https://partner.voipgrid.nl/api/permission/systemuser/profile/',
    'https://partner.voipgrid.nl/api/permission/apitoken/',
  ]) {
    test('logs out after an unauthorized response from $url', () async {
      await LogoutOnUnauthorizedResponse()(eventFor(url));

      expect(storage.user, isNull);
      verify(voip.close());
    });
  }

  test('stays logged in after an unauthorized response elsewhere', () async {
    await LogoutOnUnauthorizedResponse()(
      eventFor('https://partner.voipgrid.nl/api/cdr/record/'),
    );

    expect(storage.user, isNotNull);
    verifyZeroInteractions(voip);
  });

  test('does nothing while still onboarding', () async {
    storage.hasCompletedOnboarding = false;

    await LogoutOnUnauthorizedResponse()(
      eventFor('https://partner.voipgrid.nl/api/permission/apitoken/'),
    );

    expect(storage.user, isNotNull);
    verifyZeroInteractions(voip);
  });

  group('isUrlThatShouldTriggerLogout', () {
    test('matches urls that contain one of the paths', () {
      expect(
        LogoutOnUnauthorizedResponse().isUrlThatShouldTriggerLogout(
          '/api/permission/apitoken/?query',
        ),
        isTrue,
      );
    });

    test('does not match an empty url', () {
      expect(
        LogoutOnUnauthorizedResponse().isUrlThatShouldTriggerLogout(''),
        isFalse,
      );
    });
  });
}
