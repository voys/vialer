import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/call_failure_reason.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/track_outbound_call_failed.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  test('tracks a failed voip call by default', () {
    TrackOutboundCallFailedUseCase()(
      reason: CallFailureReason.noMicrophonePermission,
    );

    verify(
      metrics.track('call-outbound-failed', {
        'reason': 'noMicrophonePermission',
        'voip': true,
        'message': null,
      }),
    );
  });

  test('tracks a failed call through call with a message', () {
    TrackOutboundCallFailedUseCase()(
      reason: CallFailureReason.unknown,
      isVoip: false,
      message: 'Busy',
    );

    verify(
      metrics.track('call-outbound-failed', {
        'reason': 'unknown',
        'voip': false,
        'message': 'Busy',
      }),
    );
  });
}
