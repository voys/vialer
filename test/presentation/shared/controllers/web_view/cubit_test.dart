import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/auto_login.dart';
import 'package:vialer/data/models/voipgrid/web_page.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/presentation/shared/controllers/web_view/cubit.dart';
import 'package:vialer/presentation/shared/controllers/web_view/state.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockAuthRepository auth;
  late MockMetricsRepository metrics;

  setUp(() async {
    await registerInMemoryStorage(
      user: TestFactory.user(email: 'jan@example.com'),
    );
    auth = MockAuthRepository();
    metrics = MockMetricsRepository();
    registerMock<AuthRepository>(auth);
    registerMock<MetricsRepository>(metrics);
    when(auth.getAutoLoginToken()).thenAnswer((_) async => 'secret-token');
  });

  group('WebViewState', () {
    test('is loaded only once a url is known', () {
      expect(const WebViewState.loadingUrl().isLoaded, isFalse);
      expect(const WebViewState.loadPortalUrlError().isLoaded, isFalse);
      expect(
        const WebViewState.loadWebViewError(description: 'x').isLoaded,
        isFalse,
      );
      expect(const WebViewState.loadedUrl(url: 'a').isLoaded, isTrue);
      expect(const WebViewState.loadedWebView(url: 'a').isLoaded, isTrue);
    });

    test('exposes the url of loaded states and an empty one otherwise', () {
      expect(const WebViewState.loadedUrl(url: 'a').url, 'a');
      expect(const WebViewState.loadedWebView(url: 'b').url, 'b');
      expect(const WebViewState.loadingUrl().url, isEmpty);
      expect(const WebViewState.loadPortalUrlError().url, isEmpty);
      expect(
        const WebViewState.loadWebViewError(description: 'x').url,
        isEmpty,
      );
    });
  });

  test('starts out loading the url', () async {
    final cubit = WebViewCubit(WebPage.stats);

    expect(cubit.state, const LoadingUrl());

    await pumpEventQueue();
    await cubit.close();
  });

  test('loads an auto login url for an authenticated page', () async {
    final cubit = WebViewCubit(WebPage.stats);
    await pumpEventQueue();

    final state = cubit.state;
    expect(state, isA<LoadedUrl>());
    final url = Uri.parse(state.url);
    expect(url.path, '/user/autologin/');
    expect(url.queryParameters, {
      'username': 'jan@example.com',
      'token': 'secret-token',
      'next': '/stats/dashboard/',
    });

    await cubit.close();
  });

  test('tracks that the page was opened', () async {
    final cubit = WebViewCubit(WebPage.dialPlan);
    await pumpEventQueue();

    verify(
      metrics.track('web-view-opened', {'page': 'dialPlan'}),
    ).called(1);

    await cubit.close();
  });

  test('does not need an auto login token for the password reset', () async {
    final cubit = WebViewCubit(WebPage.passwordReset);
    await pumpEventQueue();

    expect(Uri.parse(cubit.state.url).path, '/user/password_reset/');
    verifyNever(auth.getAutoLoginToken());

    await cubit.close();
  });

  test('shows a portal error when auto login fails', () async {
    when(auth.getAutoLoginToken()).thenThrow(AutoLoginException());

    final cubit = WebViewCubit(WebPage.stats);
    await pumpEventQueue();

    expect(cubit.state, const LoadPortalUrlError());
    verifyNever(metrics.track(any, any));

    await cubit.close();
  });

  test('reload goes back to loading and loads the url again', () async {
    when(auth.getAutoLoginToken()).thenThrow(AutoLoginException());
    final cubit = WebViewCubit(WebPage.stats);
    await pumpEventQueue();

    when(auth.getAutoLoginToken()).thenAnswer((_) async => 'secret-token');
    final states = <WebViewState>[];
    final subscription = cubit.stream.listen(states.add);

    cubit.reload();
    await pumpEventQueue();

    expect(states.first, const LoadingUrl());
    expect(states.last, isA<LoadedUrl>());

    await subscription.cancel();
    await cubit.close();
  });

  test('notifyWebViewLoaded marks the web view as loaded', () async {
    final cubit = WebViewCubit(WebPage.stats);
    await pumpEventQueue();

    cubit.notifyWebViewLoaded('https://example.com/done');

    expect(
      cubit.state,
      const LoadedWebView(url: 'https://example.com/done'),
    );

    await cubit.close();
  });

  test('notifyWebViewHadError shows the error description', () async {
    final cubit = WebViewCubit(WebPage.stats);
    await pumpEventQueue();

    cubit.notifyWebViewHadError(404, 'Not found');

    expect(cubit.state, const LoadWebViewError(description: 'Not found'));

    await cubit.close();
  });
}
