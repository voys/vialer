import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/voip/toggle_hold.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('toggles hold and tracks it', () async {
    final voip = registerMock<VoipRepository>(MockVoipRepository());
    final metrics = registerMock<MetricsRepository>(MockMetricsRepository());

    await ToggleHoldVoipCallUseCase()();

    verifyInOrder([
      metrics.track('call-ongoing-hold-toggled'),
      voip.toggleHold(),
    ]);
    verifyNever(voip.hold());
  });
}
