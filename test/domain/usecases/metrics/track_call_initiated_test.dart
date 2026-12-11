import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/domain/usecases/metrics/track_call_initiated.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    final connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.mobile);
  });

  for (final (direction, name) in [
    (CallDirection.inbound, 'inbound'),
    (CallDirection.outbound, 'outbound'),
  ]) {
    test('tracks an $name voip call with the connection', () async {
      TrackVoipCallStartedUseCase()(via: 'dialer', direction: direction);
      await pumpEventQueue();

      verify(
        metrics.track('voip-call-started', {
          'via': 'dialer',
          'direction': name,
          'connection': 'ConnectivityType.mobile',
        }),
      );
    });
  }
}
