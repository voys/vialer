import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/track_permission.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('tracks whether the permission was granted', () {
    final metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);

    TrackPermissionUseCase()(type: 'microphone', granted: false);

    verify(
      metrics.track('permission', {'type': 'microphone', 'granted': false}),
    );
  });
}
