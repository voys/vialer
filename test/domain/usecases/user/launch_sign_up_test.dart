import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/user/get_brand.dart';
import 'package:vialer/domain/usecases/user/launch_sign_up.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';
import 'url_launcher_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('opens sign up outside the app and tracks it', () async {
    final launched = mockUrlLauncher();
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    final signUpUrl = GetBrand()().signUpUrl;

    LaunchSignUp()();
    await pumpEventQueue();

    expect(launched.single['url'], signUpUrl.toString());
    expect(launched.single['useWebView'], false);
    expect(launched.single['useSafariVC'], false);
    verify(metrics.track('url-sign-up-launched', {'url': signUpUrl}));
  });
}
