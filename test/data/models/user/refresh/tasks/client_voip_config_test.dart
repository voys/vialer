import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_voip_config.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/calling/voip/client_voip_config_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockClientVoipConfigRepository repository;
  late MockMetricsRepository metrics;

  setUp(() {
    repository = MockClientVoipConfigRepository();
    registerMock<ClientVoipConfigRepository>(repository);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  test('replaces the voip config and tracks the change', () async {
    final current = TestFactory.clientVoipConfig();
    final latest = TestFactory.clientVoipConfig();
    final user = TestFactory.user(client: TestFactory.client(voip: current));
    when(repository.get()).thenAnswer((_) async => latest);

    final mutator = await const RefreshClientVoipConfig()(user);

    expect(mutator(user).client.voip, latest);
    verify(
      metrics.track('server-config-changed', {
        'from': current.toString(),
        'to': latest.toString(),
      }),
    );
  });

  test('does not track an unchanged config', () async {
    final config = TestFactory.clientVoipConfig();
    final user = TestFactory.user(client: TestFactory.client(voip: config));
    when(repository.get()).thenAnswer((_) async => config);

    final mutator = await const RefreshClientVoipConfig()(user);

    expect(mutator(user).client.voip, config);
    verifyNever(metrics.track(any, any));
  });

  test('does not track replacing the fallback config', () async {
    final latest = TestFactory.clientVoipConfig();
    final user = TestFactory.user(
      client: TestFactory.client(voip: ClientVoipConfig.fallback()),
    );
    when(repository.get()).thenAnswer((_) async => latest);

    final mutator = await const RefreshClientVoipConfig()(user);

    expect(mutator(user).client.voip, latest);
    verifyNever(metrics.track(any, any));
  });
}
