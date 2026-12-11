import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voipgrid/web_page.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/domain/usecases/voipgrid/get_web_page_url.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  const token = 'auto-login-token';

  late MockAuthRepository auth;
  late User user;

  setUp(() async {
    auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);
    when(auth.getAutoLoginToken()).thenAnswer((_) async => token);
    user = TestFactory.user(
      client: TestFactory.client(id: 1234, uuid: 'client-uuid').copyWith(
        openingHoursModules: () => [
          TestFactory.openingHoursModule(id: 'module-1'),
          TestFactory.openingHoursModule(id: 'module-2'),
        ],
      ),
      uuid: 'user-uuid',
    );
    await registerInMemoryStorage(user: user);
  });

  Future<Uri> urlFor(WebPage page) async =>
      Uri.parse(await GetWebPageUrlUseCase()(page: page));

  test('links to the password reset page without logging in', () async {
    final url = await urlFor(WebPage.passwordReset);

    expect(url.path, '/user/password_reset/');
    expect(url.queryParameters, isEmpty);
    verifyNever(auth.getAutoLoginToken());
  });

  test('logs in automatically before going to a page', () async {
    final url = await urlFor(WebPage.dialPlan);

    expect(url.path, '/user/autologin/');
    expect(url.queryParameters, {
      'username': user.email,
      'token': token,
      'next': '/dialplan/',
    });
  });

  const expectedNextPages = {
    WebPage.dialPlan: '/dialplan/',
    WebPage.stats: '/stats/dashboard/',
    WebPage.addDestination: '/fixeddestination/add/',
    WebPage.calls: '/client/1234/call/',
    WebPage.openingHoursBasicList: '/client/client-uuid/openinghoursbasic/',
    WebPage.openingHoursBasicEdit:
        '/client/client-uuid/openinghoursbasic/module-1/change/',
    WebPage.addVoicemail: '/client/1234/voicemail/add/',
    WebPage.telephonySettings:
        '/client/1234/user/user-uuid/change/#tc0=user-tab-2',
    WebPage.featureAnnouncements: '/featureannouncements?interface=mobile',
    WebPage.intelligence: '/client/1234/ai/add/',
  };

  for (final MapEntry(key: page, value: next) in expectedNextPages.entries) {
    test('goes to $next for ${page.name}', () async {
      expect((await urlFor(page)).queryParameters['next'], next);
    });
  }

  test('maps every page', () {
    expect(
      {...expectedNextPages.keys, WebPage.passwordReset},
      WebPage.values.toSet(),
    );
  });

  test('passes on a failure to get a login token', () async {
    when(
      auth.getAutoLoginToken(),
    ).thenAnswer((_) async => throw Exception('offline'));

    await expectLater(
      GetWebPageUrlUseCase()(page: WebPage.stats),
      throwsException,
    );
  });

  group('replacePlaceholders', () {
    test('returns null without a url', () {
      expect(
        GetWebPageUrlUseCase().replacePlaceholders(url: null, user: user),
        isNull,
      );
    });

    test('replaces every occurrence of a placeholder', () {
      expect(
        GetWebPageUrlUseCase().replacePlaceholders(
          url: '/{clientId}/{clientId}/{userId}',
          user: user,
        ),
        '/1234/1234/user-uuid',
      );
    });

    test('leaves unknown placeholders alone', () {
      expect(
        GetWebPageUrlUseCase().replacePlaceholders(
          url: '/client/{unknown}/',
          user: user,
        ),
        '/client/{unknown}/',
      );
    });

    test('leaves a placeholder without a value in place', () {
      final userWithoutModules = TestFactory.user();

      expect(
        GetWebPageUrlUseCase().replacePlaceholders(
          url: '/openinghoursbasic/{openingHoursUuid}/change/',
          user: userWithoutModules,
        ),
        '/openinghoursbasic/{openingHoursUuid}/change/',
      );
    });
  });
}
