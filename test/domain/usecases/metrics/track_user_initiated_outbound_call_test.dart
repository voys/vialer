import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/track_user_initiated_outbound_call.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('tracks how the call was started', () {
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);

    TrackUserInitiatedOutboundCall()(
      via: 'dialer',
      isVoip: true,
      type: CallType.pickupGroup,
    );

    verify(
      metrics.track('call-outbound-by-user-initiated', {
        'via': 'dialer',
        'voip': true,
        'type': 'CallType.pickupGroup',
      }),
    );
  });
}
