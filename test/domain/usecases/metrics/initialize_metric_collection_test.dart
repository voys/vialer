import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/initialize_metric_collection.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';
import '../user/pigeon_host_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Tests run on the host, which is not Android, so the iOS key is used.
  test('initializes native and app metrics with the iOS key', () async {
    final nativeInitialized = mockPigeonHostApi('NativeMetrics.initialize');
    final env = MockEnvRepository();
    registerMock<EnvRepository>(env);
    when(env.segmentIosKey).thenReturn('ios-key');
    when(env.segmentAndroidKey).thenReturn('android-key');
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);

    await InitializeMetricCollection()();
    await pumpEventQueue();

    verify(metrics.initialize('ios-key'));
    expect(nativeInitialized, hasLength(1));
  });
}
