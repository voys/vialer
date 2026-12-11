import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/track_copy_number.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('tracks number-copied', () {
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);

    TrackCopyNumberUseCase()();

    verify(metrics.track('number-copied'));
  });
}
