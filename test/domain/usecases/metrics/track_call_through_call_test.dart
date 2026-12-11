import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/domain/usecases/metrics/track_call_through_call.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('tracks a call through call with the connection', () async {
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    final connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);

    await TrackCallThroughCallUseCase()(
      via: 'recents',
      direction: CallDirection.outbound,
    );

    verify(
      metrics.track('call-through-call-started', {
        'via': 'recents',
        'voip': false,
        'direction': 'outbound',
        'connection': 'ConnectivityType.wifi',
      }),
    );
  });
}
