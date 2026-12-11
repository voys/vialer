import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/track_toggle_hold.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('tracks call-ongoing-hold-toggled', () {
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);

    TrackToggleHoldUseCase()();

    verify(metrics.track('call-ongoing-hold-toggled'));
  });
}
