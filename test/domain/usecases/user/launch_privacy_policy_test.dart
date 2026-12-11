import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/user/get_brand.dart';
import 'package:vialer/domain/usecases/user/launch_privacy_policy.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';
import 'url_launcher_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('opens the privacy policy of the brand and tracks it', () async {
    final launched = mockUrlLauncher();
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);

    LaunchPrivacyPolicy()();
    await pumpEventQueue();

    expect(launched.single['url'], GetBrand()().privacyPolicyUrl.toString());
    verify(metrics.track('url-privacy-policy-launched'));
  });
}
