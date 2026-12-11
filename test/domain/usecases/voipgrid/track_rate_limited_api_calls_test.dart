import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/voipgrid/track_rate_limited_api_calls.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('tracks the url of the rate limited request', () {
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);

    TrackRateLimitedApiCalls()(
      'https://partner.voipgrid.nl/api/userdestination/',
    );

    verify(
      metrics.track('api-request-rate-limited', {
        'url': 'https://partner.voipgrid.nl/api/userdestination/',
      }),
    ).called(1);
  });
}
